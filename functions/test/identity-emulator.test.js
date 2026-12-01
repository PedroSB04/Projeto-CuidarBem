'use strict';
const {test, before, after} = require('node:test');
const assert = require('node:assert/strict');
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {getAuth} = require('firebase-admin/auth');
const {createIdentityService} = require('../src/identity');
const {randomBytes} = require('node:crypto');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
let app, db, service;
let clock = Date.now();
const project=process.env.GCLOUD_PROJECT || 'demo-cuidarbem';
const req = (id, data, verified = true) => ({auth: {uid: id, token: {email_verified: verified, email: `${id}@example.test`}}, data, rawRequest: {ip: '127.0.0.1'}});
const install = () => randomBytes(16).toString('hex');
async function profile(id, role) { await service.createProfile(req(id, {nome: `Teste ${id}`, tipo_perfil: role})); }
async function invite(id) { return service.issueInvite(req(id, {installation: install(), requestId: install()})); }
before(() => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  assert.ok(project.startsWith('demo-'));
  app = initializeApp({projectId: project}, 'identity-tests');
  db = getFirestore(app); service = createIdentityService(db, () => clock);
});
after(async () => { await deleteApp(app); });
test('perfil exige identidade e verificacao, impede troca e campos extras', async () => {
  await assert.rejects(service.createProfile({data: {}}), {code: 'unauthenticated'});
  await assert.rejects(service.createProfile(req('unverified', {nome: 'Teste', tipo_perfil: 'Idoso'}, false)), {code: 'permission-denied'});
  await assert.rejects(service.createProfile(req('invalid', {nome: 'Teste', tipo_perfil: 'Idoso', admin: true})), {code: 'invalid-argument'});
  await profile('elder', 'Idoso'); await profile('caregiver', 'Cuidador');
  await assert.rejects(profile('elder', 'Cuidador'), {code: 'failed-precondition'});
});
test('convite idempotente, resgate concorrente unico e revogacao resiste a replay', async () => {
  await profile('elder2', 'Idoso'); await profile('caregiver2', 'Cuidador'); await profile('caregiver3', 'Cuidador');
  const request = req('elder2', {installation: install(), requestId: install()});
  const invitation = await service.issueInvite(request);
  assert.match(invitation.code, /^[A-Z0-9]{6}$/);
  assert.deepEqual(await service.issueInvite(request), invitation);
  const results = await Promise.allSettled(['caregiver2', 'caregiver3'].map((id) => service.redeemInvite(req(id, {code: invitation.code.toLowerCase(), installation: install()}))));
  assert.equal(results.filter((r) => r.status === 'fulfilled').length, 1);
  const winner = results[0].status === 'fulfilled' ? 'caregiver2' : 'caregiver3';
  const repeat = req(winner, {code: invitation.code, installation: install()});
  await service.redeemInvite(repeat);
  assert.equal((await db.collection('vinculos').where('id_idoso', '==', 'elder2').get()).size, 1);
  await assert.rejects(service.revokeLink(req('caregiver', {link: `elder2~${winner}`})), {code: 'permission-denied'});
  await service.revokeLink(req('elder2', {link: `elder2~${winner}`}));
  await service.revokeLink(req('elder2', {link: `elder2~${winner}`}));
  await assert.rejects(service.redeemInvite(repeat), {code: 'failed-precondition'});
});
test('expiracao inclusiva, convite substituido e limitacao de erros', async () => {
  await profile('expiring', 'Idoso'); await profile('retrying', 'Cuidador');
  const old = await invite('expiring'), current = await invite('expiring');
  await assert.rejects(service.redeemInvite(req('retrying', {code: old.code, installation: install()})), {code: 'failed-precondition'});
  clock = current.expiresAt;
  await assert.rejects(service.redeemInvite(req('retrying', {code: current.code, installation: install()})), {code: 'failed-precondition'});
  const request = req('retrying', {code: '------', installation: install()});
  for (let i = 0; i < 9; i++) await assert.rejects(service.redeemInvite(request));
  await assert.rejects(service.redeemInvite(request), {code: 'resource-exhausted'});
});
test('vinculos N:M exigem convites separados e permitem revinculo novo apos revogacao', async () => {
  for (const id of ['nm-elder1', 'nm-elder2']) await profile(id, 'Idoso');
  for (const id of ['nm-care1', 'nm-care2']) await profile(id, 'Cuidador');
  for (const [elder, caregiver] of [['nm-elder1', 'nm-care1'], ['nm-elder1', 'nm-care2'], ['nm-elder2', 'nm-care1']]) {
    const invitation = await invite(elder);
    await service.redeemInvite(req(caregiver, {code: invitation.code, installation: install()}));
  }
  assert.equal((await db.collection('vinculos').where('id_idoso', '==', 'nm-elder1').get()).size, 2);
  await service.revokeLink(req('nm-care1', {link: 'nm-elder1~nm-care1'}));
  const fresh = await invite('nm-elder1');
  await service.redeemInvite(req('nm-care1', {code: fresh.code, installation: install()}));
  assert.equal((await db.doc('vinculos/nm-elder1~nm-care1').get()).data().status, 'ativo');
});
test('Auth e callable reais: email nao verificado bloqueado, verificado cria perfil', async () => {
  const auth = getAuth(app);
  const email = 'http-fixture@example.test', password = 'Fixture-Only-1234!';
  const user = await auth.createUser({email, password, emailVerified: false});
  const clientConfiguration = JSON.parse(readFileSync(resolve(__dirname, '../../firebase.local.json'), 'utf8').replace(/^\uFEFF/, ''));
  assert.ok(clientConfiguration.FIREBASE_API_KEY, 'Configuracao real de cliente ausente; nao inventar chave.');
  async function token() {
    const authHost=process.env.FIREBASE_AUTH_EMULATOR_HOST;
    assert.ok(/^127\.0\.0\.1:(9099|9199)$/.test(authHost));
    const response = await fetch(`http://${authHost}/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(clientConfiguration.FIREBASE_API_KEY)}`, {method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({email, password, returnSecureToken: true})});
    assert.equal(response.status, 200); return (await response.json()).idToken;
  }
  async function call(idToken) {
    const functionsPort=process.env.FIREBASE_AUTH_EMULATOR_HOST.endsWith(':9199')?5101:5001;
    return fetch(`http://127.0.0.1:${functionsPort}/${project}/us-central1/createProfile`, {method: 'POST', headers: {'Content-Type': 'application/json', Authorization: `Bearer ${idToken}`}, body: JSON.stringify({data: {nome: 'Fixture HTTP', tipo_perfil: 'Cuidador'}})});
  }
  assert.equal((await call(await token())).status, 403);
  await auth.updateUser(user.uid, {emailVerified: true});
  assert.equal((await call(await token())).status, 200);
  assert.equal((await db.doc(`usuarios/${user.uid}`).get()).data().tipo_perfil, 'Cuidador');
});
