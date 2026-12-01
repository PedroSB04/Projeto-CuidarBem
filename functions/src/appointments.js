'use strict';
const {Timestamp} = require('firebase-admin/firestore');
const {HttpsError} = require('firebase-functions/v2/https');
const {DateTime, IANAZone} = require('luxon');
const {identity, uid, fields, hash} = require('./identity');
const {integer, text} = require('./treatment-policy');
const invalid = (message) => { throw new HttpsError('invalid-argument', message); };
function instant(value) {
  if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(\.\d{1,3})?Z$/.test(value)) invalid('Informe um instante UTC.');
  const parsed = DateTime.fromISO(value, {setZone:true});
  if (!parsed.isValid) invalid('Data invalida.');
  return parsed.toMillis();
}
function appointment(data, now) {
  fields(data, ['tipo','descricao','local','especialidade','data_hora','horario_local','fuso','requer_jejum','instrucoes_jejum','inicio_jejum','avisos_jejum']);
  if (!['consulta','exame'].includes(data.tipo) || typeof data.requer_jejum !== 'boolean') invalid('Tipo invalido.');
  const result = {tipo:data.tipo, descricao:text(data.descricao,120), local:text(data.local,200), especialidade:text(data.especialidade,100,true), fuso:text(data.fuso,100), requer_jejum:data.requer_jejum};
  if (!IANAZone.isValidZone(result.fuso)) invalid('Fuso invalido.');
  const at = instant(data.data_hora);
  if (at <= now) invalid('Selecione um horario futuro.');
  if (DateTime.fromMillis(at,{zone:result.fuso}).toFormat("yyyy-MM-dd'T'HH:mm") !== data.horario_local) invalid('Horario e fuso nao correspondem.');
  if (at % 60000 !== 0) invalid('Use precisao de minutos.');
  if (!Array.isArray(data.avisos_jejum) || data.avisos_jejum.length > 2) invalid('Informe ate dois avisos de jejum.');
  let start = null, reminders = [];
  const instructions = text(data.instrucoes_jejum,500,true);
  if (data.requer_jejum) {
    if (data.tipo !== 'exame' || !instructions) invalid('Jejum exige exame e instrucoes do responsavel.');
    start = instant(data.inicio_jejum);
    reminders = data.avisos_jejum.map(instant).sort((a,b)=>a-b);
    if (start >= at || reminders.some((t)=>t>=at) || new Set(reminders).size !== reminders.length) invalid('Jejum e avisos devem anteceder o exame.');
    if (start % 60000 !== 0 || reminders.some((t)=>t%60000 !== 0)) invalid('Use precisao de minutos.');
  } else if (instructions || data.inicio_jejum !== null || data.avisos_jejum.length) invalid('Remova o jejum desativado.');
  return {...result, horario_local:data.horario_local, data_hora:Timestamp.fromMillis(at), instrucoes_jejum:instructions,
    inicio_jejum:start === null ? null : Timestamp.fromMillis(start), avisos_jejum:reminders.map((t)=>Timestamp.fromMillis(t))};
}
function createAppointmentService(db, now = Date.now) {
  async function authorize(tx, actor, elder) {
    const [care, patient, link] = await tx.getAll(db.doc(`usuarios/${actor}`),db.doc(`usuarios/${elder}`),db.doc(`vinculos/${elder}~${actor}`));
    if (care.data()?.tipo_perfil !== 'Cuidador' || patient.data()?.tipo_perfil !== 'Idoso' || link.data()?.status !== 'ativo' || link.data()?.id_idoso !== elder || link.data()?.id_cuidador !== actor) throw new HttpsError('permission-denied','Vinculo indisponivel.');
  }
  async function change(request, cancel) {
    const actor = identity(request), data = request.data;
    fields(data,cancel ? ['elder','appointmentId','expectedVersion','opId','originActor'] : ['elder','appointmentId','expectedVersion','opId','originActor','appointment']);
    if (data.originActor !== actor) throw new HttpsError('unauthenticated','Conta de origem divergente.');
    const elder=uid(data.elder);
    for (const value of [data.appointmentId,data.opId]) if (typeof value !== 'string' || !/^[a-f0-9]{32}$/.test(value)) invalid('Identificador invalido.');
    const expected=integer(data.expectedVersion);
    // Validar a data futura somente depois de reconhecer uma repeticao ja aplicada.
    const fingerprint=hash(JSON.stringify([cancel,elder,data.appointmentId,expected,data.appointment ?? null]));
    const limitRef=db.doc(`_appointment_limits/${hash(actor)}`);
    await db.runTransaction(async (tx)=>{
      const old=(await tx.get(limitRef)).data();
      const value=old && old.until>now() ? old : {count:0,until:now()+60000};
      if (value.count>=120) throw new HttpsError('resource-exhausted','Aguarde antes de tentar novamente.');
      tx.set(limitRef,{...value,count:value.count+1});
    });
    return db.runTransaction(async (tx)=>{
      await authorize(tx,actor,elder);
      const opRef=db.doc(`_appointment_ops/${actor}~${data.opId}`), op=await tx.get(opRef);
      if (op.exists) {
        if (op.data().fingerprint !== fingerprint) throw new HttpsError('failed-precondition','Operacao reutilizada.');
        return op.data().result;
      }
      const ref=db.doc(`idosos/${elder}/consultas_exames/${data.appointmentId}`), current=await tx.get(ref), old=current.data();
      if ((old?.versao || 0)!==expected || old?.cancelada || (cancel && !old)) throw new HttpsError('failed-precondition','Agenda alterada. Atualize antes de continuar.');
      const version=expected+1, at=Timestamp.fromMillis(now());
      const desired=cancel ? {...old,cancelada:true,cancelado_em:at} : {...appointment(data.appointment,now()),cancelada:false};
      tx.set(ref,{...desired,id_consulta:data.appointmentId,versao:version,autor_uid:actor,criado_em:old?.criado_em || at,atualizado_em:at});
      tx.create(db.collection(`idosos/${elder}/auditoria`).doc(),{acao:cancel?'cancelAppointment':'saveAppointment',id_consulta:data.appointmentId,versao:version,autor_uid:actor,criado_em:at,anterior:old || null});
      const result={ok:true,versao:version};
      tx.create(opRef,{fingerprint,result,autor_uid:actor,recebido_em:at});
      return result;
    });
  }
  return {saveAppointment:(r)=>change(r,false),cancelAppointment:(r)=>change(r,true)};
}
module.exports={createAppointmentService,appointment,instant};
