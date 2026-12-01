'use strict';
const {test,beforeEach,afterEach} = require('node:test');
const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
const {initializeApp,deleteApp} = require('firebase-admin/app');
const {getFirestore,Timestamp} = require('firebase-admin/firestore');
const {createClinicalService} = require('../src/clinical');
const {createAutomation} = require('../src/automation');
const {createDeviceService} = require('../src/devices');
const {hash} = require('../src/identity');
const {deadline} = require('../src/automation-records');
const id = () => randomBytes(16).toString('hex');
const req = (uid,data) => ({auth:{uid,token:{email_verified:true}},data});
let app,db,clinical,devices,clock,worker,sends,queues;
const token = 'fixture-token-not-real-'.repeat(3);
beforeEach(async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  clock = Date.parse('2026-11-30T12:00:00Z');
  app = initializeApp({projectId:`demo-cb-unit-${id().slice(0,8)}`},id()); db = getFirestore(app);
  clinical = createClinicalService(db,()=>clock); devices = createDeviceService(db,()=>clock);
  sends = []; queues = [];
  worker = createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,enqueue:async (...args)=>queues.push(args),send:async (...args)=>sends.push(args)});
  for (const [uid,role] of [['elder','Idoso'],['care','Cuidador'],['other','Cuidador']]) await db.doc(`usuarios/${uid}`).set({tipo_perfil:role});
  await db.doc('vinculos/elder~care').set({id_idoso:'elder',id_cuidador:'care',status:'ativo'});
});
afterEach(async () => deleteApp(app));
async function fixture(initial = 1500) {
  const medId = id();
  await clinical.saveTreatment(req('care',{elder:'elder',medId,expectedVersion:0,treatment:{nome_remedio:'Fixture',dosagem:'Receita de teste',instrucoes_uso:'',unidade_estoque:'comprimido',consumo_milesimos:500,estoque_minimo_milesimos:500,estoque_inicial_milesimos:initial,horarios:['08:00','20:00'],dias:[1,2,3,4,5,6,7],inicio:'2026-11-30',fim:null,fuso:'America/Sao_Paulo'}}));
  const dose = (await db.collection('idosos/elder/registros_doses').where('id_medicamento','==',medId).get()).docs[0];
  await dose.ref.update({horario_previsto:Timestamp.fromMillis(clock-31*60000)});
  return {medId,dose,data:{elder:'elder',doseId:dose.id,version:1}};
}
const confirm = (dose,action='tomado',extra={}) => clinical.confirmDose(req('elder',{elder:'elder',doseId:dose.id,opId:id(),action,declaredAt:new Date(clock).toISOString(),reason:action === 'ignorado' ? 'Teste de nao tomada' : '',...extra}));
async function bind(installation = id(), customToken = token, actor = 'care') {
  await devices(req(actor,{originActor:actor,installation,token:customToken,enabled:true,platform:'android'})); return installation;
}
async function lateAndExpand() {
  for (const old of (await db.collection('_devices').get()).docs) await old.ref.update({active:false});
  const f = await fixture(); await bind(); await worker.checkDose(f.data);
  const event = await db.doc(`_alert_events/${hash(`late|elder|${f.dose.id}`)}`).get();
  await worker.expand(event.id);
  return {...f,event,delivery:(await db.collection('_push_outbox').where('event','==',event.id).get()).docs[0]};
}
test('CT-07: concorrencia e repeticao geram um atraso/evento; tarefa antiga nao altera terminais',async () => {
  const f = await fixture();
  await Promise.all([worker.checkDose(f.data),worker.checkDose(f.data)]);
  assert.equal((await f.dose.ref.get()).data().status,'atrasado');
  assert.equal((await db.collection('_alert_events').where('kind','==','dose').get()).size,1);
  await confirm(f.dose);
  assert.equal((await worker.checkDose(f.data)).state,'obsolete');
  assert.equal((await db.doc(`idosos/elder/alertas_doses/${f.dose.id}`).get()).data().ativo,false);
  const g = await fixture(); await confirm(g.dose,'ignorado');
  assert.equal((await worker.checkDose(g.data)).state,'obsolete');
  const h = await fixture(); await h.dose.ref.update({cancelado:true});
  assert.equal((await worker.checkDose(h.data)).state,'obsolete');
});
test('adiamento revalida versao e prazo; tarefa antiga nao antecipa atraso',async () => {
  const f = await fixture();
  await confirm(f.dose,'adiado',{snoozeNumber:1});
  assert.equal((await worker.checkDose(f.data)).state,'obsolete');
  const d = (await f.dose.ref.get()).data(); assert.equal(deadline(d),clock+1800000);
  clock += 29*60000; assert.equal((await worker.checkDose({...f.data,version:2})).state,'early');
  clock += 2*60000; assert.equal((await worker.checkDose({...f.data,version:2})).state,'late');
});
test('outbox agenda deterministico e suporta resposta perdida / task-already-exists',async () => {
  const f = await fixture(); const key = hash(`dose|elder|${f.dose.id}|1`);
  let calls = 0;
  const w = createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,send:async()=>{},enqueue:async()=>{calls++; if (calls === 1) throw new Error('Injected outage'); const e = new Error(); e.code='functions/task-already-exists'; throw e; }});
  await assert.rejects(w.schedule(key));
  assert.equal((await db.doc(`_task_outbox/${key}`).get()).data().state,'pending');
  clock += 60001; await w.schedule(key);
  assert.equal((await db.doc(`_task_outbox/${key}`).get()).data().state,'queued');
});
test('revogacao e confirmacao tardia impedem envio pendente; fanout e idempotente',async () => {
  const f = await lateAndExpand(); await worker.expand(f.event.id);
  assert.equal((await db.collection('_push_outbox').get()).size,1);
  await db.doc('vinculos/elder~care').update({status:'revogado'}); await worker.deliver(f.delivery.id);
  assert.equal(sends.length,0); assert.equal((await f.delivery.ref.get()).data().state,'cancelled');
  await db.doc('vinculos/elder~care').update({status:'ativo'});
  const g = await lateAndExpand(); await confirm(g.dose); await worker.deliver(g.delivery.id);
  assert.equal(sends.length,0);
});
test('troca de conta / mesmo token nao entrega aviso da conta anterior',async () => {
  const f = await lateAndExpand();
  await bind(id(),token,'other'); await worker.deliver(f.delivery.id);
  assert.equal(sends.length,0); assert.equal((await f.delivery.ref.get()).data().state,'cancelled');
  await assert.rejects(devices(req('elder',{originActor:'elder',installation:id(),enabled:true,token,platform:'android'})),{code:'permission-denied'});
  await assert.rejects(devices(req('care',{originActor:'other',installation:id(),enabled:false})),{code:'unauthenticated'});
});
test('desativar instalacao remove indice e impede entregas; token invalido e limpo',async()=>{
  const f=await lateAndExpand(); const install=f.delivery.data().installation;
  await devices(req('care',{originActor:'care',installation:install,enabled:false}));
  await worker.deliver(f.delivery.id); assert.equal(sends.length,0);
  assert.equal((await db.doc(`_token_owners/${hash(token)}`).get()).exists,false);
  const g=await lateAndExpand(); const active=g.delivery.data().installation;
  const w=createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,enqueue:async()=>{},send:async()=>{const e=new Error();e.code='messaging/invalid-registration-token';throw e;}});
  await w.deliver(g.delivery.id);
  assert.equal((await db.doc(`_devices/${active}`).get()).data().active,false);
});
test('tratamento arquivado nao envia aviso de compra pendente',async()=>{
  await bind(); const f=await fixture(200);
  await clinical.archiveTreatment(req('care',{elder:'elder',medId:f.medId,expectedVersion:1}));
  const events=await db.collection('_alert_events').where('kind','==','stock').get();
  for (const event of events.docs) await worker.expand(event.id);
  assert.equal((await db.collection('_push_outbox').get()).size,0);
});
test('falha transitoria fica pendente; erro de token antigo nao remove renovacao',async () => {
  const f = await lateAndExpand(); let calls = 0;
  const w = createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,enqueue:async()=>{},send:async()=>{calls++; if (calls === 1) throw new Error('Injected transport'); }});
  await w.deliver(f.delivery.id); assert.equal((await f.delivery.ref.get()).data().state,'pending');
  clock += 120001; await w.deliver(f.delivery.id); assert.equal((await f.delivery.ref.get()).data().state,'sent');
  const g = await lateAndExpand(); const install = g.delivery.data().installation;
  const w2 = createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,enqueue:async()=>{},send:async()=>{
    await bind(install,token+'renewed'); const e = new Error('Injected invalid token'); e.code='messaging/registration-token-not-registered'; throw e;
  }});
  await w2.deliver(g.delivery.id);
  assert.equal((await db.doc(`_devices/${install}`).get()).data().active,true);
});
test('lease recupera falha depois do efeito externo, sem prometer envio unico',async () => {
  const f = await lateAndExpand(); const original = db.runTransaction.bind(db); let failNext = false, calls = 0;
  db.runTransaction = (...args) => { if (failNext) { failNext=false; return Promise.reject(new Error('Injected acknowledgement failure')); } return original(...args); };
  const w = createAutomation(db,{now:()=>clock,renew:clinical.renewWindowInternal,enqueue:async()=>{},send:async()=>{ calls++; if (calls===1) failNext=true; }});
  try {
    await assert.rejects(w.deliver(f.delivery.id));
    assert.equal((await f.delivery.ref.get()).data().state,'sending');
    await w.deliver(f.delivery.id); assert.equal(calls,1);
    clock += 120001; await w.deliver(f.delivery.id); assert.equal(calls,2);
    assert.equal((await f.delivery.ref.get()).data().state,'sent');
  } finally { db.runTransaction = original; }
});
test('episodios de estoque nao duplicam; reposicao e novo estoque baixo criam outro episodio',async () => {
  const f = await fixture(200);
  assert.equal((await db.collection('_alert_events').where('kind','==','stock').get()).size,1);
  for (const delta of [1000,-1000]) await clinical.stockMovement(req('care',{elder:'elder',medId:f.medId,opId:id(),delta,reason:'Teste'}));
  const events = await db.collection('_alert_events').where('kind','==','stock').get();
  assert.equal(events.size,2);
  for (const event of events.docs) await worker.expand(event.id);
  assert.equal(events.docs.filter((e)=>e.data().episode === 2).length,1);
});
test('reconciliacao renova doses sem cliente e recupera vencidas sem Task',async () => {
  const f = await fixture(); const previous = (await f.dose.ref.get()).data().horario_previsto.toMillis();
  clock += 8*86400000;
  await worker.reconcile();
  assert.equal((await f.dose.ref.get()).data().status,'atrasado');
  assert.equal((await f.dose.ref.get()).data().horario_previsto.toMillis(),previous);
  const all = await db.collection('idosos/elder/registros_doses').where('id_medicamento','==',f.medId).get();
  assert.ok(all.docs.some((d)=>d.data().horario_previsto.toMillis()>clock));
  const size = all.size; await worker.reconcile();
  assert.equal((await all.query.get()).size,size);
});
