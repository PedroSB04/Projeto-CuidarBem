'use strict';
const {Timestamp} = require('firebase-admin/firestore');
const {HttpsError} = require('firebase-functions/v2/https');
const {identity, fields, hash} = require('./identity');
function createDeviceService(db, now = Date.now) {
  return async function updateDevice(request) {
    const actor = identity(request), data = request.data;
    fields(data, ['installation','token','platform','enabled','originActor']);
    if (data.originActor !== actor) throw new HttpsError('unauthenticated', 'Conta de origem divergente.');
    if (typeof data.installation !== 'string' || !/^[a-f0-9]{32}$/.test(data.installation) || typeof data.enabled !== 'boolean') throw new HttpsError('invalid-argument', 'Instalacao invalida.');
    if (data.enabled && (typeof data.token !== 'string' || data.token.length < 20 || data.token.length > 4096 || !['android','ios'].includes(data.platform))) throw new HttpsError('invalid-argument', 'Registro invalido.');
    return db.runTransaction(async (tx) => {
      const user = await tx.get(db.doc(`usuarios/${actor}`));
      if (user.data()?.tipo_perfil !== 'Cuidador') throw new HttpsError('permission-denied', 'Perfil nao autorizado.');
      const ref = db.doc(`_devices/${data.installation}`), old = (await tx.get(ref)).data();
      const oldIndex = old?.token ? db.doc(`_token_owners/${hash(old.token)}`) : null;
      const oldOwner = oldIndex ? await tx.get(oldIndex) : null;
      const limitRef = db.doc(`_device_limits/${hash(actor)}`), limit = (await tx.get(limitRef)).data();
      if (limit?.until > now() && limit.count >= 60) throw new HttpsError('resource-exhausted', 'Aguarde antes de renovar.');
      if (!data.enabled && old && old.owner_uid !== actor) return {ok: true};
      tx.set(limitRef, {count: limit?.until > now() ? limit.count + 1 : 1, until: now()+60000});
      if (oldIndex && oldOwner?.data()?.installation === data.installation && oldOwner.data().owner_uid === old.owner_uid) tx.delete(oldIndex);
      const generation = (old?.generation || 0) + (old?.owner_uid === actor && old?.token === data.token && old?.active === data.enabled ? 0 : 1);
      tx.set(ref, {owner_uid: actor, generation, token: data.enabled ? data.token : null, platform: data.enabled ? data.platform : old?.platform || null, active: data.enabled, updated_at: Timestamp.fromMillis(now())});
      if (data.enabled) tx.set(db.doc(`_token_owners/${hash(data.token)}`), {owner_uid: actor, installation: data.installation, generation});
      return {ok: true};
    });
  };
}
module.exports = {createDeviceService};
