'use strict';
const {HttpsError} = require('firebase-functions/v2/https');
const {Timestamp} = require('firebase-admin/firestore');
const {identity, uid, fields, hash} = require('./identity');
const {integer, text, treatment, windowOccurrences} = require('./treatment-policy');
const {taskRecord, stockEvent} = require('./automation-records');
const fail = (message) => { throw new HttpsError('failed-precondition', message); };
const fingerprintOf = (data) => hash(JSON.stringify(Object.keys(data).filter((key)=>key!=='originActor').sort().map((key) => [key, data[key]])));
function origin(data,actor) {
  if(data.originActor !== undefined && data.originActor !== actor) throw new HttpsError('unauthenticated','Entre na conta de origem para enviar esta operacao.');
}
function identifier(value) {
  if (typeof value !== 'string' || !/^[a-f0-9]{32}$/.test(value)) throw new HttpsError('invalid-argument', 'Identificador invalido.');
  return value;
}
function createClinicalService(db, now = Date.now) {
  async function limit(actor) {
    const ref = db.doc(`_clinical_limits/${hash(actor)}`);
    await db.runTransaction(async (tx) => {
      const old = (await tx.get(ref)).data();
      const current = old && old.until > now() ? old : {count: 0, until: now() + 60000};
      if (current.count >= 300) throw new HttpsError('resource-exhausted', 'Aguarde antes de tentar novamente.');
      tx.set(ref, {...current, count: current.count + 1});
    });
  }
  async function authorize(tx, actor, elder, manage = false) {
    uid(elder);
    const user = await tx.get(db.doc(`usuarios/${actor}`));
    const patient = actor === elder ? user : await tx.get(db.doc(`usuarios/${elder}`));
    if (patient.data()?.tipo_perfil !== 'Idoso') throw new HttpsError('permission-denied', 'Sem acesso.');
    if (actor === elder && user.data()?.tipo_perfil === 'Idoso' && !manage) return;
    if (user.data()?.tipo_perfil !== 'Cuidador') throw new HttpsError('permission-denied', 'Sem acesso.');
    const link = await tx.get(db.doc(`vinculos/${elder}~${actor}`));
    if (link.data()?.status !== 'ativo' || link.data()?.id_idoso !== elder || link.data()?.id_cuidador !== actor) throw new HttpsError('permission-denied', 'Vinculo nao esta ativo.');
  }
  function stock(tx, elder, medRef, med, amount, delta, actor, opId, reason, missing = 0) {
    integer(amount); const at = Timestamp.fromMillis(now());
    const low = amount <= med.estoque_minimo_milesimos;
    const since = low ? (med.estoque_baixo && med.alerta_estoque_baixo_em ? med.alerta_estoque_baixo_em : at) : null;
    const episode = (med.estoque_episodio || 0) + (low && !med.estoque_baixo ? 1 : 0);
    tx.update(medRef, {estoque_milesimos: amount, estoque_baixo: low, alerta_estoque_baixo_em: since, estoque_episodio: episode});
    if (low && !med.estoque_baixo) stockEvent(tx, db, elder, medRef.id, episode, at);
    tx.create(db.doc(`idosos/${elder}/movimentos_estoque/${opId}`), {id_medicamento: medRef.id, delta_milesimos: delta, saldo_milesimos: amount, faltante_milesimos: missing, autor_uid: actor, motivo: reason, criado_em: at});
    tx.set(db.doc(`idosos/${elder}/alertas_estoque/${medRef.id}`), {ativo: low, desde: since, episodio: episode, resolvido_em: low ? null : at});
  }
  async function save(request, mode, internal = false) {
    if (internal && mode !== 'refresh') throw new Error('Internal operation forbidden');
    const actor = internal ? null : identity(request), data = request.data;
    fields(data, mode === 'save' ? ['elder', 'medId', 'expectedVersion', 'treatment','originActor'] : ['elder', 'medId', 'expectedVersion','originActor']);
    if (!internal) origin(data,actor);
    const elder = uid(data.elder), id = identifier(data.medId);
    const expected = integer(data.expectedVersion);
    const desired = mode === 'save' ? treatment(data.treatment) : null;
    if (!internal) await limit(actor);
    return db.runTransaction(async (tx) => {
      if (internal) {
        if ((await tx.get(db.doc(`usuarios/${elder}`))).data()?.tipo_perfil !== 'Idoso') fail('Perfil indisponivel.');
      } else await authorize(tx, actor, elder, mode !== 'refresh');
      const ref = db.doc(`idosos/${elder}/medicamentos/${id}`);
      const snapshot = await tx.get(ref), old = snapshot.data();
      if ((old?.versao || 0) !== expected) fail('Tratamento foi alterado. Atualize antes de salvar.');
      if (!old && mode !== 'save') fail('Tratamento indisponivel.');
      if (old && mode === 'save' && (desired.unidade_estoque !== old.unidade_estoque || desired.estoque_inicial_milesimos !== 0)) fail('Unidade e saldo inicial nao podem ser substituidos. Use movimentacao de estoque ou novo tratamento.');
      const version = mode === 'refresh' ? old.versao : expected + 1;
      const med = mode === 'save' ? {...desired, id_medicamento: id, versao: version, ativo: old?.ativo ?? true, escala_estoque: 1000, estoque_milesimos: old?.estoque_milesimos ?? desired.estoque_inicial_milesimos} : {...old, versao: version, ativo: mode !== 'archive'};
      delete med.estoque_inicial_milesimos;
      if (mode === 'refresh' && !old.ativo) fail('Tratamento arquivado.');
      const future = await tx.get(db.collection(`idosos/${elder}/registros_doses`).where('id_medicamento', '==', id).where('cancelado', '==', false).where('horario_previsto', '>=', Timestamp.fromMillis(now())).limit(200));
      if (future.size >= 200) fail('Muitas ocorrencias futuras; revisao necessaria antes da alteracao.');
      const terminalTimes = new Set(future.docs.filter((d) => ['tomado','ignorado'].includes(d.data().status)).map((d) => d.data().horario_previsto.toMillis()));
      const generated = med.ativo ? windowOccurrences(med, now()) : {occurrences: [], warnings: []};
      const items = generated.occurrences.filter((o) => !terminalTimes.has(o.millis)).map((o) => ({...o, id: hash(`${elder}|${id}|${o.millis}|${version}`)}));
      const refs = items.map((o) => db.doc(`idosos/${elder}/registros_doses/${o.id}`));
      const existing = refs.length ? await tx.getAll(...refs) : [];
      if (mode !== 'refresh') {
        for (const dose of future.docs) if (['pendente', 'adiado'].includes(dose.data().status)) tx.update(dose.ref, {cancelado: true, cancelado_em: Timestamp.fromMillis(now()), versao: dose.data().versao + 1});
        const low = med.estoque_milesimos <= med.estoque_minimo_milesimos;
        const since = low ? (old?.alerta_estoque_baixo_em || Timestamp.fromMillis(now())) : null;
        const episode = (old?.estoque_episodio || 0) + (low && !old?.estoque_baixo ? 1 : 0);
        med.estoque_episodio = episode;
        if (low && !old?.estoque_baixo) stockEvent(tx, db, elder, id, episode, Timestamp.fromMillis(now()));
        tx.set(ref, {...med, atualizado_em: Timestamp.fromMillis(now()), autor_uid: actor, estoque_baixo: low, alerta_estoque_baixo_em: since});
        tx.set(db.doc(`idosos/${elder}/alertas_estoque/${id}`), {ativo: low, desde: since, episodio: episode, resolvido_em: low ? null : Timestamp.fromMillis(now())});
        if (!old) tx.create(db.doc(`idosos/${elder}/movimentos_estoque/inicial_${id}`), {id_medicamento: id, delta_milesimos: med.estoque_milesimos, saldo_milesimos: med.estoque_milesimos, faltante_milesimos: 0, autor_uid: actor, motivo: 'saldo inicial', criado_em: Timestamp.fromMillis(now())});
        tx.create(db.collection(`idosos/${elder}/auditoria`).doc(), {acao: mode, id_medicamento: id, versao: version, autor_uid: actor, criado_em: Timestamp.fromMillis(now())});
      }
      items.forEach((o, i) => {
        if (!existing[i].exists) { const record = {id_registro: o.id, id_medicamento: id, versao_tratamento: version, versao: 1, nome_remedio: med.nome_remedio, dosagem: med.dosagem, instrucoes_uso: med.instrucoes_uso, unidade_estoque: med.unidade_estoque, consumo_milesimos: med.consumo_milesimos, fuso: med.fuso, horario_local: o.local, horario_previsto: Timestamp.fromMillis(o.millis), status: 'pendente', cancelado: false}; tx.create(refs[i], record); taskRecord(tx, db, elder, o.id, record); }
      });
      tx.set(db.doc(`_maintenance/${elder}~${id}`), {elder, medId: id, ativo: med.ativo, versao_tratamento: version, horizonte_ate: Timestamp.fromMillis(now() + 6 * 86400000), avisos_fuso: generated.warnings});
      return {ok: true, versao: version, avisos_fuso: generated.warnings};
    });
  }
  return {
    async renewWindowInternal(elder, medId) {
      uid(elder); identifier(medId);
      const med = (await db.doc(`idosos/${elder}/medicamentos/${medId}`).get()).data();
      if (!med?.ativo) return;
      return save({data:{elder,medId,expectedVersion:med.versao}}, 'refresh', true);
    },
    saveTreatment: (r) => save(r, 'save'), archiveTreatment: (r) => save(r, 'archive'), refreshDoseWindow: (r) => save(r, 'refresh'),
    async stockMovement(request) {
      const actor = identity(request), data = request.data;
      fields(data, ['elder','medId','opId','delta','reason','originActor']);
      origin(data,actor);
      const elder = uid(data.elder), id = identifier(data.medId), opId = identifier(data.opId);
      integer(data.delta, -1000000000); if (data.delta === 0) fail('Informe uma quantidade diferente de zero.');
      const reason = text(data.reason, 200);
      await limit(actor);
      return db.runTransaction(async (tx) => {
        await authorize(tx, actor, elder, true);
        const opRef = db.doc(`idosos/${elder}/operacoes/${opId}`), op = await tx.get(opRef);
        const fingerprint = fingerprintOf(data);
        if (op.exists) { if (op.data().autor_uid !== actor || op.data().fingerprint !== fingerprint) fail('Operacao reutilizada com dados diferentes.'); return op.data().result; }
        const medRef = db.doc(`idosos/${elder}/medicamentos/${id}`), med = (await tx.get(medRef)).data();
        if (!med) fail('Medicamento indisponivel.');
        const amount = integer(med.estoque_milesimos + data.delta);
        stock(tx, elder, medRef, med, amount, data.delta, actor, opId, reason);
        const result = {ok: true, saldo_milesimos: amount};
        tx.create(opRef, {autor_uid: actor, fingerprint, result, recebido_em: Timestamp.fromMillis(now())});
        return result;
      });
    },
    async confirmDose(request) {
      const actor = identity(request), data = request.data;
      fields(data, ['elder','doseId','opId','action','declaredAt','reason','snoozeNumber','originActor']);
      origin(data,actor);
      const elder = uid(data.elder), opId = identifier(data.opId);
      if (typeof data.doseId !== 'string' || !/^[a-f0-9]{64}$/.test(data.doseId) || !['tomado','ignorado','adiado'].includes(data.action)) throw new HttpsError('invalid-argument', 'Acao invalida.');
      const declared = typeof data.declaredAt === 'string' && /Z$/.test(data.declaredAt) ? Date.parse(data.declaredAt) : NaN;
      if (!Number.isFinite(declared) || declared < -62135596800000 || declared > 253402300799999) throw new HttpsError('invalid-argument', 'Instante UTC invalido.');
      const reason = text(data.reason, 200, actor === elder && ['tomado','adiado'].includes(data.action));
      if (data.action === 'adiado') integer(data.snoozeNumber, 1, 2);
      else if (data.snoozeNumber !== undefined) throw new HttpsError('invalid-argument', 'Campos incompatíveis com a ação.');
      await limit(actor);
      return db.runTransaction(async (tx) => {
        await authorize(tx, actor, elder);
        const opRef = db.doc(`idosos/${elder}/operacoes/${opId}`), op = await tx.get(opRef);
        const fingerprint = fingerprintOf(data);
        if (op.exists) { if (op.data().autor_uid !== actor || op.data().fingerprint !== fingerprint) fail('Operacao reutilizada com dados diferentes.'); return op.data().result; }
        const doseRef = db.doc(`idosos/${elder}/registros_doses/${data.doseId}`), dose = (await tx.get(doseRef)).data();
        if (!dose || dose.cancelado) fail('Dose cancelada ou indisponivel. Revise a acao local.');
        if (data.action === 'adiado') {
          if (!['pendente','adiado','atrasado'].includes(dose.status) || data.snoozeNumber !== (dose.numero_adiamentos || 0) + 1 || declared < dose.horario_previsto.toMillis() || declared > now() + 120000 || now() < dose.horario_previsto.toMillis()) fail('Adiamento indisponivel. Atualize a dose.');
          const until = Math.min(declared, now()) + 900000;
          const deadline = Math.max(dose.horario_previsto.toMillis() + 1800000, until + 900000);
          tx.update(doseRef, {status: dose.status === 'atrasado' ? 'atrasado' : 'adiado', numero_adiamentos: data.snoozeNumber, adiado_ate: Timestamp.fromMillis(until), prazo_atraso: Timestamp.fromMillis(deadline), versao: dose.versao + 1});
          taskRecord(tx, db, elder, data.doseId, {...dose, status:dose.status === 'atrasado' ? 'atrasado' : 'adiado', versao:dose.versao+1, adiado_ate:Timestamp.fromMillis(until)});
          tx.create(db.collection(`idosos/${elder}/auditoria`).doc(), {acao:'adiar', id_registro:data.doseId, autor_uid:actor, declarado_em:Timestamp.fromMillis(declared), recebido_em:Timestamp.fromMillis(now()), motivo:reason});
          const result = {ok:true, status:dose.status === 'atrasado' ? 'atrasado' : 'adiado', adiado_ate:until, prazo_atraso:deadline};
          tx.create(opRef, {autor_uid:actor,fingerprint,result,recebido_em:Timestamp.fromMillis(now())});
          return result;
        }
        if (['tomado','ignorado'].includes(dose.status)) {
          if (dose.status !== data.action) fail('Dose ja finalizada com outra acao.');
          const result = {ok: true, repetida: true, status: dose.status};
          tx.create(opRef, {autor_uid: actor, fingerprint, result, recebido_em: Timestamp.fromMillis(now())}); return result;
        }
        const medRef = db.doc(`idosos/${elder}/medicamentos/${dose.id_medicamento}`), med = (await tx.get(medRef)).data();
        if (!med || med.unidade_estoque !== dose.unidade_estoque) fail('Estoque requer revisao.');
        const missing = data.action === 'tomado' ? Math.max(0, dose.consumo_milesimos - med.estoque_milesimos) : 0;
        if (data.action === 'tomado') stock(tx, elder, medRef, med, Math.max(0, med.estoque_milesimos - dose.consumo_milesimos), -Math.min(med.estoque_milesimos, dose.consumo_milesimos), actor, data.doseId, 'tomada', missing);
        tx.update(doseRef, {status: data.action, autor_uid: actor, motivo: reason, declarado_em: Timestamp.fromMillis(declared), recebido_em: Timestamp.fromMillis(now()), data_hora_confirmacao: data.action === 'tomado' ? Timestamp.fromMillis(now()) : null, falta_estoque_milesimos: missing, alerta_resolvido_em: dose.status === 'atrasado' ? Timestamp.fromMillis(now()) : null, versao: dose.versao + 1});
        tx.set(db.doc(`idosos/${elder}/alertas_doses/${data.doseId}`), {ativo:false,resolvido_em:Timestamp.fromMillis(now()),id_registro:data.doseId}, {merge:true});
        const result = {ok: true, status: data.action, falta_estoque_milesimos: missing};
        tx.create(opRef, {autor_uid: actor, fingerprint, result, recebido_em: Timestamp.fromMillis(now())});
        return result;
      });
    },
  };
}
module.exports = {createClinicalService};
