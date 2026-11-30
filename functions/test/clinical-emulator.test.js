'use strict';
const {test, before, after} = require('node:test');
const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getFirestore, Timestamp} = require('firebase-admin/firestore');
const {createClinicalService} = require('../src/clinical');
const {hash} = require('../src/identity');
let app, db, service;
const clock = Date.parse('2026-11-29T10:00:00Z');
const id = () => randomBytes(16).toString('hex');
const req = (actor, data) => ({auth: {uid: actor, token: {email_verified: true}}, data});
const plan = () => ({nome_remedio: 'Teste clinico', dosagem: 'Texto da receita', instrucoes_uso: 'Orientacao cadastrada', unidade_estoque: 'comprimido', consumo_milesimos: 500, estoque_minimo_milesimos: 500, estoque_inicial_milesimos: 1500, horarios: ['08:00','20:00'], dias: [1,2,3,4,5,6,7], inicio: '2026-11-29', fim: null, fuso: 'America/Sao_Paulo'});
async function fixture(changes = {}) {
  const medId = id();
  await service.saveTreatment(req('clinic-care', {elder: 'clinic-elder', medId, expectedVersion: 0, treatment: {...plan(), ...changes}}));
  const doses = await db.collection('idosos/clinic-elder/registros_doses').where('id_medicamento','==',medId).get();
  return {medId, doses: doses.docs.sort((a,b) => a.data().horario_previsto.toMillis()-b.data().horario_previsto.toMillis())};
}
const confirmation = (dose, changes = {}) => ({elder: 'clinic-elder', doseId: dose.id, opId: id(), action: 'tomado', declaredAt: new Date(clock).toISOString(), reason: '', ...changes});
before(async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  app = initializeApp({projectId: 'demo-cuidarbem'}, 'clinical-tests'); db = getFirestore(app); service = createClinicalService(db, () => clock);
  await db.doc('usuarios/clinic-elder').set({tipo_perfil: 'Idoso'});
  await db.doc('usuarios/clinic-care').set({tipo_perfil: 'Cuidador'});
  await db.doc('vinculos/clinic-elder~clinic-care').set({id_idoso: 'clinic-elder', id_cuidador: 'clinic-care', status: 'ativo'});
});
after(async () => deleteApp(app));
test('CT-06: adiamento idempotente limita duas acoes e preserva prazo e auditoria', async () => {
  const {medId,doses}=await fixture();
  await assert.rejects(service.confirmDose(req('clinic-elder',confirmation(doses[0],{action:'adiado',snoozeNumber:1}))),{code:'failed-precondition'});
  await doses[0].ref.update({horario_previsto:Timestamp.fromMillis(clock-1200000)});
  const data=confirmation(doses[0],{action:'adiado',snoozeNumber:1});
  const result=await service.confirmDose(req('clinic-elder',data));
  assert.equal(result.adiado_ate,clock+900000); assert.equal(result.prazo_atraso,clock+1800000);
  assert.deepEqual(await service.confirmDose(req('clinic-elder',data)),result);
  await service.confirmDose(req('clinic-elder',{...data,opId:id(),snoozeNumber:2}));
  await assert.rejects(service.confirmDose(req('clinic-elder',{...data,opId:id(),snoozeNumber:2})),{code:'failed-precondition'});
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data().estoque_milesimos,1500);
  await service.confirmDose(req('clinic-elder',confirmation(doses[0])));
  await assert.rejects(service.confirmDose(req('clinic-elder',{...data,opId:id(),snoozeNumber:2})),{code:'failed-precondition'});
});
test('CT-06: adiar depois de atrasado preserva alerta existente', async () => {
  const {doses}=await fixture();
  await doses[0].ref.update({horario_previsto:Timestamp.fromMillis(clock-3600000),status:'atrasado',alerta_criado_em:Timestamp.fromMillis(clock-1000)});
  const result=await service.confirmDose(req('clinic-elder',confirmation(doses[0],{action:'adiado',snoozeNumber:1})));
  assert.equal(result.status,'atrasado');
  const dose=(await doses[0].ref.get()).data();
  assert.equal(dose.status,'atrasado'); assert.equal(dose.alerta_criado_em.toMillis(),clock-1000);
});
test('CT-03: cria ocorrencias, renova sem duplicar, edita preservando historico e arquiva', async () => {
  const {medId, doses} = await fixture(); assert.equal(doses.length, 14);
  const data = {elder: 'clinic-elder', medId, expectedVersion: 1};
  await service.refreshDoseWindow(req('clinic-elder', data));
  assert.equal((await db.collection('idosos/clinic-elder/registros_doses').where('id_medicamento','==',medId).get()).size, 14);
  await service.confirmDose(req('clinic-elder', confirmation(doses[0])));
  await service.saveTreatment(req('clinic-care', {...data, treatment: {...plan(), nome_remedio: 'Texto novo', estoque_inicial_milesimos: 0}}));
  assert.equal((await doses[0].ref.get()).data().nome_remedio, 'Teste clinico');
  assert.equal((await doses[1].ref.get()).data().cancelado, true);
  await assert.rejects(service.saveTreatment(req('clinic-care', {...data, treatment: plan()})), {code: 'failed-precondition'});
  await service.archiveTreatment(req('clinic-care', {...data, expectedVersion: 2}));
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data().ativo, false);
  await assert.rejects(service.confirmDose(req('clinic-elder', confirmation(doses[1]))), {code: 'failed-precondition'});
});
test('CT-05: duas sessoes e opIds distintos baixam estoque uma unica vez', async () => {
  const {medId, doses} = await fixture();
  const data = confirmation(doses[0]);
  await Promise.all([service.confirmDose(req('clinic-elder', data)), service.confirmDose(req('clinic-care', {...data, opId: id(), reason: 'Confirmacao assistida'}))]);
  await service.confirmDose(req('clinic-elder', {...data}));
  await service.confirmDose(req('clinic-elder', {...data,originActor:'clinic-elder'}));
  const med = (await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data();
  assert.equal(med.estoque_milesimos, 1000);
  assert.equal((await db.collection('idosos/clinic-elder/movimentos_estoque').where('id_medicamento','==',medId).get()).size, 2);
  await assert.rejects(service.confirmDose(req('clinic-elder', {...data, action: 'ignorado', reason: 'Mudanca'})), {code:'failed-precondition'});
});
test('CT-05: ignorar nao consome; falta nao bloqueia tomada; reposicao resolve episodio', async () => {
  const {medId, doses} = await fixture({estoque_inicial_milesimos: 200});
  await service.confirmDose(req('clinic-elder', confirmation(doses[0], {action: 'ignorado', reason: 'Nao tomou'})));
  await doses[1].ref.update({status: 'atrasado', alerta_criado_em: Timestamp.fromMillis(clock-1000)});
  const result = await service.confirmDose(req('clinic-elder', confirmation(doses[1])));
  assert.equal(result.falta_estoque_milesimos, 300);
  assert.equal((await doses[1].ref.get()).data().alerta_resolvido_em.toMillis(), clock);
  assert.ok((await doses[1].ref.get()).data().alerta_criado_em);
  const operation = req('clinic-care', {elder: 'clinic-elder', medId, opId: id(), delta: 2000, reason: 'Reposicao'});
  await service.stockMovement(operation); await service.stockMovement(operation);
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data().estoque_milesimos, 2000);
  assert.equal((await db.doc(`idosos/clinic-elder/alertas_estoque/${medId}`).get()).data().ativo, false);
  await assert.rejects(service.stockMovement(req('clinic-care', {...operation.data, delta: 1})), {code:'failed-precondition'});
});
test('autorizacao: perfil, email, campos, motivo e vinculo atual inclusive replay', async () => {
  const {medId, doses} = await fixture();
  await assert.rejects(service.saveTreatment(req('clinic-elder', {elder:'clinic-elder',medId:id(),expectedVersion:0,treatment:plan()})), {code:'permission-denied'});
  await assert.rejects(service.confirmDose(req('clinic-care', confirmation(doses[0]))), {code:'invalid-argument'});
  await assert.rejects(service.confirmDose({...req('clinic-elder', confirmation(doses[0])), auth:null}), {code:'unauthenticated'});
  await assert.rejects(service.confirmDose(req('clinic-elder', {...confirmation(doses[0]), admin:true})), {code:'invalid-argument'});
  const data = confirmation(doses[0], {reason:'Assistida'});
  await service.confirmDose(req('clinic-care',data));
  await db.doc('vinculos/clinic-elder~clinic-care').update({status:'revogado'});
  await assert.rejects(service.confirmDose(req('clinic-care',data)), {code:'permission-denied'});
  await assert.rejects(service.stockMovement(req('clinic-care',{elder:'clinic-elder',medId,opId:id(),delta:1000,reason:'Reposicao'})), {code:'permission-denied'});
  await db.doc('vinculos/clinic-elder~clinic-care').update({status:'ativo'});
});
test('edicoes concorrentes nao sobrescrevem versao; ajuste invalido nao altera saldo', async () => {
  const {medId}=await fixture();
  const results=await Promise.allSettled(['Edicao A','Edicao B'].map((nome) => service.saveTreatment(req('clinic-care',{elder:'clinic-elder',medId,expectedVersion:1,treatment:{...plan(),nome_remedio:nome,estoque_inicial_milesimos:0}}))));
  assert.equal(results.filter((r)=>r.status==='fulfilled').length,1);
  await assert.rejects(service.stockMovement(req('clinic-care',{elder:'clinic-elder',medId,opId:id(),delta:-5000,reason:'Ajuste invalido'})),{code:'invalid-argument'});
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data().estoque_milesimos,1500);
});
test('limite clinico do servidor bloqueia abuso antes de gravar dados de saude', async () => {
  await db.doc(`_clinical_limits/${hash('limited-care')}`).set({count:300,until:clock+60000});
  const medId=id();
  await assert.rejects(service.saveTreatment(req('limited-care',{elder:'clinic-elder',medId,expectedVersion:0,treatment:plan()})),{code:'resource-exhausted'});
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).exists,false);
});
test('troca de sessao durante envio nao atribui operacao a outro usuario',async()=>{
  const {medId,doses}=await fixture();
  await assert.rejects(service.confirmDose(req('clinic-care',confirmation(doses[0],{reason:'Assistida',originActor:'clinic-elder'}))),{code:'unauthenticated'});
  await assert.rejects(service.stockMovement(req('clinic-care',{elder:'clinic-elder',medId,opId:id(),delta:500,reason:'Reposicao',originActor:'clinic-elder'})),{code:'unauthenticated'});
  assert.equal((await db.doc(`idosos/clinic-elder/medicamentos/${medId}`).get()).data().estoque_milesimos,1500);
  assert.equal((await doses[0].ref.get()).data().status,'pendente');
});
