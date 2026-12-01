'use strict';
const {randomUUID} = require('node:crypto');
const {Timestamp, FieldPath} = require('firebase-admin/firestore');
const {hash, uid} = require('./identity');
const {eligible, deadline, taskRecord} = require('./automation-records');
const ts = (time) => Timestamp.fromMillis(time);
function createAutomation(db, {enqueue, send, renew, now = Date.now}) {
  async function sourceActive(event) {
    const path = event.kind === 'dose' ? `idosos/${event.elder}/registros_doses/${event.source}` : `idosos/${event.elder}/alertas_estoque/${event.source}`;
    const data = (await db.doc(path).get()).data();
    if (event.kind === 'dose') return !!data && !data.cancelado && data.status === 'atrasado';
    const med = (await db.doc(`idosos/${event.elder}/medicamentos/${event.source}`).get()).data();
    return !!data?.ativo && data.episodio === event.episode && med?.ativo === true;
  }
  async function checkDose(data) {
    uid(data.elder);
    if (!/^[a-f0-9]{64}$/.test(data.doseId || '') || !Number.isSafeInteger(data.version)) throw new Error('Invalid task');
    return db.runTransaction(async (tx) => {
      const ref = db.doc(`idosos/${data.elder}/registros_doses/${data.doseId}`);
      const dose = (await tx.get(ref)).data();
      if (!eligible(dose) || dose.versao !== data.version) return {state:'obsolete'};
      if (now() < deadline(dose)) return {state:'early'};
      const eventId = hash(`late|${data.elder}|${data.doseId}`);
      tx.update(ref, {status:'atrasado', versao:dose.versao+1, alerta_criado_em:ts(now()), prazo_atraso:ts(deadline(dose))});
      tx.set(db.doc(`idosos/${data.elder}/alertas_doses/${data.doseId}`), {ativo:true, criado_em:ts(now()), id_registro:data.doseId});
      tx.set(db.doc(`_alert_events/${eventId}`), {elder:data.elder, source:data.doseId, kind:'dose', state:'pending', created_at:ts(now())});
      return {state:'late'};
    });
  }
  async function schedule(id) {
    const ref = db.doc(`_task_outbox/${id}`), intent = (await ref.get()).data();
    if (!intent || intent.state !== 'pending' || intent.retry_at.toMillis() > now()) return;
    const dose = (await db.doc(`idosos/${intent.elder}/registros_doses/${intent.doseId}`).get()).data();
    if (!eligible(dose) || dose.versao !== intent.version) { await ref.update({state:'obsolete'}); return; }
    try {
      await enqueue({elder:intent.elder,doseId:intent.doseId,version:intent.version}, {id, scheduleTime:new Date(Math.max(now(),deadline(dose)))});
    } catch (error) {
      if (error.code !== 'functions/task-already-exists') {
        await ref.update({retry_at:ts(now()+60000), last_error:'enqueue-failed'});
        throw new Error('Task scheduling failed');
      }
    }
    await ref.update({state:'queued', queued_at:ts(now())});
  }
  async function expand(id) {
    const ref = db.doc(`_alert_events/${id}`), event = (await ref.get()).data();
    if (!event || event.state !== 'pending') return;
    if (!await sourceActive(event)) { await ref.update({state:'resolved'}); return; }
    let cursor;
    do {
      let query = db.collection('vinculos').where('id_idoso','==',event.elder).orderBy(FieldPath.documentId()).limit(100);
      if (cursor) query = query.startAfter(cursor);
      const links = await query.get();
      for (const link of links.docs) {
        const value = link.data();
        if (value.status !== 'ativo' || link.id !== `${event.elder}~${value.id_cuidador}`) continue;
        let deviceCursor;
        do {
          let devices = db.collection('_devices').where('owner_uid','==',value.id_cuidador).orderBy(FieldPath.documentId()).limit(100);
          if (deviceCursor) devices = devices.startAfter(deviceCursor);
          const page = await devices.get();
          for (const device of page.docs) {
            const d = device.data();
            if (!d.active) continue;
            const delivery = db.doc(`_push_outbox/${hash(`${id}|${value.id_cuidador}|${device.id}|${d.generation}`)}`);
            await db.runTransaction(async (tx) => {
              if ((await tx.get(delivery)).exists) return;
              tx.create(delivery, {event:id, elder:event.elder, caregiver:value.id_cuidador, installation:device.id, generation:d.generation, state:'pending', attempts:0, retry_at:ts(0)});
            });
          }
          deviceCursor = page.size === 100 ? page.docs.at(-1) : null;
        } while (deviceCursor);
      }
      cursor = links.size === 100 ? links.docs.at(-1) : null;
    } while (cursor);
    await ref.update({state:'expanded'});
  }
  async function deliver(id) {
    const ref = db.doc(`_push_outbox/${id}`), lease = randomUUID();
    const claimed = await db.runTransaction(async (tx) => {
      const job = (await tx.get(ref)).data();
      if (!job || !['pending','sending'].includes(job.state) || job.retry_at.toMillis() > now()) return null;
      const event = (await tx.get(db.doc(`_alert_events/${job.event}`))).data();
      const link = (await tx.get(db.doc(`vinculos/${job.elder}~${job.caregiver}`))).data();
      const device = (await tx.get(db.doc(`_devices/${job.installation}`))).data();
      const owner = device?.token ? (await tx.get(db.doc(`_token_owners/${hash(device.token)}`))).data() : null;
      const user = (await tx.get(db.doc(`usuarios/${job.caregiver}`))).data();
      const elder = (await tx.get(db.doc(`usuarios/${job.elder}`))).data();
      const source = event ? (await tx.get(db.doc(event.kind === 'dose' ? `idosos/${job.elder}/registros_doses/${event.source}` : `idosos/${job.elder}/alertas_estoque/${event.source}`))).data() : null;
      const med = event?.kind === 'stock' ? (await tx.get(db.doc(`idosos/${job.elder}/medicamentos/${event.source}`))).data() : null;
      const active = event?.kind === 'dose' ? source && !source.cancelado && source.status === 'atrasado' : source?.ativo && source.episodio === event?.episode && med?.ativo === true;
      if (!active || user?.tipo_perfil !== 'Cuidador' || elder?.tipo_perfil !== 'Idoso' || link?.status !== 'ativo' || link.id_idoso !== job.elder || link.id_cuidador !== job.caregiver || !device?.active || device.owner_uid !== job.caregiver || device.generation !== job.generation || owner?.owner_uid !== job.caregiver || owner.installation !== job.installation || owner.generation !== job.generation || device.updated_at.toMillis() < now()-90*86400000) {
        tx.update(ref,{state:'cancelled'}); return null;
      }
      tx.update(ref,{state:'sending',lease,attempts:job.attempts+1,retry_at:ts(now()+120000)});
      return {...job, token:device.token};
    });
    if (!claimed) return;
    let state = 'sent', errorCode = null;
    try { await send(claimed.token, claimed.event); }
    catch (error) {
      errorCode = ['messaging/registration-token-not-registered','messaging/invalid-registration-token'].includes(error.code) ? 'invalid-token' : 'send-failed';
      state = errorCode === 'invalid-token' ? 'invalid' : 'pending';
    }
    await db.runTransaction(async (tx) => {
      const current = (await tx.get(ref)).data();
      if (current?.lease !== lease) return;
      const deviceRef = db.doc(`_devices/${claimed.installation}`);
      const device = errorCode === 'invalid-token' ? (await tx.get(deviceRef)).data() : null;
      const indexRef = db.doc(`_token_owners/${hash(claimed.token)}`);
      const owner = device ? (await tx.get(indexRef)).data() : null;
      if (device?.generation === claimed.generation && device.token === claimed.token) {
        tx.update(deviceRef,{active:false,token:null});
        if (owner?.installation === claimed.installation && owner.owner_uid === claimed.caregiver) tx.delete(indexRef);
      }
      tx.update(ref,{state,last_error:errorCode,finished_at:state === 'sent' ? ts(now()) : null,retry_at:ts(now()+Math.min(3600000,30000*2**Math.min(current.attempts,7)))});
    });
  }
  async function reconcile() {
    const cursorRef = db.doc('_worker_state/reconcile'), lease = randomUUID();
    const cursor = await db.runTransaction(async (tx) => {
      const old = (await tx.get(cursorRef)).data();
      if (old?.lease_until?.toMillis() > now()) return null;
      tx.set(cursorRef,{lease,lease_until:ts(now()+240000)}, {merge:true});
      return old?.cursor || '';
    });
    if (cursor === null) return {busy:true};
    let next = cursor;
    try {
      let query = db.collection('_maintenance').orderBy(FieldPath.documentId()).limit(25);
      if (cursor) query = query.startAfter(cursor);
      const page = await query.get();
      for (const item of page.docs) {
        const med = item.data();
        if (!med.ativo) continue;
        try {
          await renew(med.elder,med.medId);
          const doses = await db.collection(`idosos/${med.elder}/registros_doses`).where('id_medicamento','==',med.medId).where('cancelado','==',false).where('status','in',['pendente','adiado']).orderBy('horario_previsto').limit(100).get();
          for (const dose of doses.docs) {
            const d = dose.data();
            if (deadline(d) <= now()) await checkDose({elder:med.elder,doseId:dose.id,version:d.versao});
            else await db.runTransaction(async (tx) => {
              const key = hash(`dose|${med.elder}|${dose.id}|${d.versao}`);
              if (!(await tx.get(db.doc(`_task_outbox/${key}`))).exists) taskRecord(tx,db,med.elder,dose.id,d);
            });
          }
        } catch (_) { await item.ref.set({last_error:'reconciliation-failed',last_error_at:ts(now())},{merge:true}); }
      }
      next = page.size === 25 ? page.docs.at(-1).id : '';
      for (const item of (await db.collection('_task_outbox').where('state','==','pending').where('retry_at','<=',ts(now())).limit(50).get()).docs) await schedule(item.id);
      for (const item of (await db.collection('_alert_events').where('state','==','pending').limit(25).get()).docs) await expand(item.id);
      for (const item of (await db.collection('_push_outbox').where('state','in',['pending','sending']).where('retry_at','<=',ts(now())).limit(50).get()).docs) await deliver(item.id);
      return {ok:true};
    } finally {
      await db.runTransaction(async (tx) => {
        if ((await tx.get(cursorRef)).data()?.lease === lease) tx.set(cursorRef,{cursor:next,lease_until:ts(0),last_run:ts(now())},{merge:true});
      });
    }
  }
  return {checkDose,schedule,expand,deliver,reconcile};
}
module.exports = {createAutomation};
