'use strict';
const {createHash, randomInt} = require('node:crypto');
const {HttpsError} = require('firebase-functions/v2/https');
const {Timestamp} = require('firebase-admin/firestore');
const hash = (value) => createHash('sha256').update(value).digest('hex');
function uid(value) {
  if (typeof value !== 'string' || !/^[^~/\s]{1,128}$/.test(value)) throw new HttpsError('invalid-argument', 'Identidade invalida.');
  return value;
}
function fields(data, allowed) {
  if (!data || typeof data !== 'object' || Array.isArray(data) || Object.keys(data).some((key) => !allowed.includes(key))) {
    throw new HttpsError('invalid-argument', 'Dados invalidos.');
  }
}
function identity(request) {
  if (!request.auth) throw new HttpsError('unauthenticated', 'Entre na sua conta.');
  if (request.auth.token.email_verified !== true) throw new HttpsError('permission-denied', 'Verifique seu e-mail.');
  return uid(request.auth.uid);
}
function generateCode() {
  const alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
  return Array.from({length: 6}, () => alphabet[randomInt(alphabet.length)]).join('');
}
function invitationCode(value) {
  if (typeof value !== 'string' || !/^[a-zA-Z0-9]{6}$/.test(value.trim())) throw new HttpsError('invalid-argument', 'Convite invalido ou indisponivel.');
  return value.trim().toUpperCase();
}
function createIdentityService(db, now = Date.now) {
  const userRef = (id) => db.doc(`usuarios/${uid(id)}`);
  async function role(tx, id, expected) {
    const snapshot = await tx.get(userRef(id));
    if (!snapshot.exists || (expected && snapshot.data().tipo_perfil !== expected)) throw new HttpsError('permission-denied', 'Perfil sem permissao.');
    return snapshot.data();
  }
  async function limit(request, action, maximum = 10) {
    const id = identity(request);
    const installation = request.data?.installation;
    if (typeof installation !== 'string' || !/^[a-f0-9]{32}$/.test(installation)) throw new HttpsError('invalid-argument', 'Instalacao invalida.');
    const keys = [`u:${id}`, `i:${installation}`, `ip:${request.rawRequest?.ip || 'unknown'}`];
    await db.runTransaction(async (tx) => {
      const refs = keys.map((key) => db.doc(`_limits/${hash(`${action}:${key}`)}`));
      const snapshots = await tx.getAll(...refs);
      const instant = now();
      const values = snapshots.map((snapshot) => {
        const old = snapshot.data();
        return old && old.until > instant ? old : {count: 0, until: instant + 600000};
      });
      if (values.some((value, i) => value.count >= (i === 2 ? maximum * 20 : maximum))) throw new HttpsError('resource-exhausted', 'Aguarde antes de tentar novamente.');
      refs.forEach((ref, i) => tx.set(ref, {...values[i], count: values[i].count + 1}));
    });
    return id;
  }
  return {
    async createProfile(request) {
      const id = identity(request);
      fields(request.data, ['nome', 'tipo_perfil']);
      const {nome, tipo_perfil: profile} = request.data;
      if (typeof nome !== 'string' || nome.trim().length < 2 || nome.trim().length > 100 || !['Idoso', 'Cuidador'].includes(profile)) throw new HttpsError('invalid-argument', 'Nome ou perfil invalido.');
      return db.runTransaction(async (tx) => {
        const ref = userRef(id);
        const current = await tx.get(ref);
        if (current.exists) {
          if (current.data().tipo_perfil !== profile) throw new HttpsError('failed-precondition', 'Perfil ja definido.');
          return {ok: true};
        }
        tx.create(ref, {id_usuario: id, nome: nome.trim(), email: request.auth.token.email || '', tipo_perfil: profile, criado_em: Timestamp.fromMillis(now())});
        return {ok: true};
      });
    },
    async issueInvite(request) {
      const id = await limit(request, 'issue', 5);
      fields(request.data, ['installation', 'requestId']);
      const operation = request.data.requestId;
      if (typeof operation !== 'string' || !/^[a-f0-9]{32}$/.test(operation)) throw new HttpsError('invalid-argument', 'Operacao invalida.');
      for (let attempt = 0; attempt < 8; attempt++) {
        const code = generateCode();
        const result = await db.runTransaction(async (tx) => {
          await role(tx, id, 'Idoso');
          const opRef = db.doc(`_requests/${id}~${operation}`);
          const op = await tx.get(opRef);
          if (op.exists) return op.data().result;
          const inviteRef = db.doc(`_invites/${hash(code)}`);
          const collision = await tx.get(inviteRef);
          if (collision.exists) return null;
          const activeRef = db.doc(`_activeInvites/${id}`);
          const active = await tx.get(activeRef);
          const oldRef = active.exists ? db.doc(`_invites/${active.data().digest}`) : null;
          const old = oldRef ? await tx.get(oldRef) : null;
          const expiresAt = now() + 600000;
          if (old?.exists) tx.update(oldRef, {revoked: true});
          tx.create(inviteRef, {elder: id, expiresAt, consumedBy: null, revoked: false});
          tx.set(activeRef, {digest: hash(code)});
          const response = {code, expiresAt};
          tx.create(opRef, {result: response, expiresAt});
          return response;
        });
        if (result) return result;
      }
      throw new HttpsError('unavailable', 'Tente novamente.');
    },
    async redeemInvite(request) {
      // Limite confirmado em transacao separada: falhas de resgate tambem contam.
      const caregiver = await limit(request, 'redeem');
      fields(request.data, ['installation', 'code']);
      const code = invitationCode(request.data.code);
      return db.runTransaction(async (tx) => {
        const caregiverProfile = await role(tx, caregiver, 'Cuidador');
        const inviteRef = db.doc(`_invites/${hash(code)}`);
        const snapshot = await tx.get(inviteRef);
        const invitation = snapshot.data();
        if (!invitation || invitation.revoked || invitation.expiresAt <= now() || invitation.elder === caregiver || (invitation.consumedBy && invitation.consumedBy !== caregiver)) throw new HttpsError('failed-precondition', 'Convite invalido ou indisponivel.');
        const elderProfile = await role(tx, invitation.elder, 'Idoso');
        const pair = `${uid(invitation.elder)}~${caregiver}`;
        const linkRef = db.doc(`vinculos/${pair}`);
        const link = await tx.get(linkRef);
        if (invitation.consumedBy && (!link.exists || link.data().status !== 'ativo')) throw new HttpsError('failed-precondition', 'Convite indisponivel.');
        if (!invitation.consumedBy) {
          tx.set(linkRef, {id_vinculo: pair, id_idoso: invitation.elder, id_cuidador: caregiver, nome_idoso: elderProfile.nome, nome_cuidador: caregiverProfile.nome, status: 'ativo', data_inicio: Timestamp.fromMillis(now())});
          tx.update(inviteRef, {consumedBy: caregiver});
          tx.create(db.collection('_audit').doc(), {action: 'link-activated', pair, actor: caregiver, at: Timestamp.fromMillis(now())});
        }
        return {ok: true};
      });
    },
    async revokeLink(request) {
      const id = identity(request);
      fields(request.data, ['link']);
      const pair = request.data.link;
      if (typeof pair !== 'string' || pair.split('~').length !== 2) throw new HttpsError('invalid-argument', 'Vinculo invalido.');
      pair.split('~').forEach(uid);
      return db.runTransaction(async (tx) => {
        await role(tx, id);
        const ref = db.doc(`vinculos/${pair}`);
        const snapshot = await tx.get(ref);
        const link = snapshot.data();
        if (!link || ![link.id_idoso, link.id_cuidador].includes(id)) throw new HttpsError('permission-denied', 'Vinculo indisponivel.');
        const contactRef=db.doc(`idosos/${link.id_idoso}/configuracoes/emergencia`);
        const contact=(await tx.get(contactRef)).data();
        if (link.status === 'ativo') {
          tx.update(ref, {status: 'revogado', revogado_por: id, revogado_em: Timestamp.fromMillis(now())});
          tx.create(db.collection('_audit').doc(), {action: 'link-revoked', pair, actor: id, at: Timestamp.fromMillis(now())});
          if(contact?.ativo && contact.cuidador_uid===link.id_cuidador) {
            tx.set(contactRef,{id_idoso:link.id_idoso,ativo:false,cuidador_uid:null,nome:null,telefone:null,versao:contact.versao+1,autor_uid:id,atualizado_em:Timestamp.fromMillis(now())});
          }
        }
        return {ok: true};
      });
    },
  };
}
module.exports = {createIdentityService, identity, invitationCode, generateCode, hash, uid, fields};
