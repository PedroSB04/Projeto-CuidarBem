'use strict';
const {test,before,after}=require('node:test');
const assert=require('node:assert/strict');
const {randomBytes}=require('node:crypto');
const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {createAppointmentService}=require('../src/appointments');
let app,db,service;
let clock=Date.parse('2026-12-01T12:00:00Z');
const id=()=>randomBytes(16).toString('hex');
const plan=()=>({tipo:'exame',descricao:'Exame ficticio',local:'Laboratorio ficticio',especialidade:'',data_hora:'2026-12-04T13:00:00Z',horario_local:'2026-12-04T10:00',fuso:'America/Sao_Paulo',requer_jejum:true,instrucoes_jejum:'Orientacao de demonstracao',inicio_jejum:'2026-12-04T01:00:00Z',avisos_jejum:['2026-12-03T23:00:00Z','2026-12-04T09:00:00Z']});
const request=(data,actor='agenda-care')=>({auth:{uid:actor,token:{email_verified:true}},data:{...data,originActor:actor}});
const data=()=>({elder:'agenda-elder',appointmentId:id(),expectedVersion:0,opId:id(),appointment:plan()});
before(async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.endsWith(':8180'));
  app=initializeApp({projectId:'demo-cuidarbem-etapa7'},'agenda-tests');db=getFirestore(app);service=createAppointmentService(db,()=>clock);
  for(const [uid,role] of [['agenda-elder','Idoso'],['agenda-care','Cuidador'],['agenda-other','Cuidador']]) await db.doc(`usuarios/${uid}`).set({tipo_perfil:role});
  await db.doc('vinculos/agenda-elder~agenda-care').set({id_idoso:'agenda-elder',id_cuidador:'agenda-care',status:'ativo'});
});
after(async()=>deleteApp(app));
test('CT-09/10: cria, repete, edita concorrente e cancela com auditoria e historico',async()=>{
  const d=data(), result=await service.saveAppointment(request(d));
  assert.equal(result.versao,1);
  assert.deepEqual(await service.saveAppointment(request(d)),result);
  await assert.rejects(service.saveAppointment(request({...d,appointment:{...d.appointment,local:'Alterado com mesmo ID'}})),{code:'failed-precondition'});
  const edits=await Promise.allSettled(['A','B'].map((descricao)=>service.saveAppointment(request({...d,opId:id(),expectedVersion:1,appointment:{...d.appointment,descricao}}))));
  assert.equal(edits.filter((r)=>r.status==='fulfilled').length,1);
  const cancel={elder:d.elder,appointmentId:d.appointmentId,expectedVersion:2,opId:id()};
  await service.cancelAppointment(request(cancel));await service.cancelAppointment(request(cancel));
  const saved=(await db.doc(`idosos/${d.elder}/consultas_exames/${d.appointmentId}`).get()).data();
  assert.equal(saved.cancelada,true);assert.equal(saved.versao,3);assert.ok(saved.criado_em);assert.ok(saved.cancelado_em);
  assert.equal((await db.collection(`idosos/${d.elder}/auditoria`).where('id_consulta','==',d.appointmentId).get()).size,3);
  await assert.rejects(service.saveAppointment(request({...d,opId:id(),expectedVersion:3})),{code:'failed-precondition'});
});
test('agenda: idoso/terceiro/conta trocada/email nao verificado e vinculo revogado negados',async()=>{
  const d=data();
  for(const actor of ['agenda-elder','agenda-other']) await assert.rejects(service.saveAppointment(request(d,actor)),{code:'permission-denied'});
  await assert.rejects(service.saveAppointment({...request(d),auth:null}),{code:'unauthenticated'});
  await assert.rejects(service.saveAppointment({...request(d),auth:{uid:'agenda-care',token:{email_verified:false}}}),{code:'permission-denied'});
  await assert.rejects(service.saveAppointment({...request(d),data:{...request(d).data,originActor:'agenda-other'}}),{code:'unauthenticated'});
  await service.saveAppointment(request(d));
  await db.doc('vinculos/agenda-elder~agenda-care').update({status:'revogado'});
  await assert.rejects(service.saveAppointment(request(d)),{code:'permission-denied'});
  await assert.rejects(service.cancelAppointment(request({elder:d.elder,appointmentId:d.appointmentId,expectedVersion:1,opId:id()})),{code:'permission-denied'});
  await db.doc('vinculos/agenda-elder~agenda-care').update({status:'ativo'});
});
test('agenda: resposta perdida pode ser recuperada mesmo depois do horario do exame',async()=>{
  const d=data();await service.saveAppointment(request(d));
  const original=clock;
  try { clock=Date.parse('2026-12-05T12:00:00Z');assert.equal((await service.saveAppointment(request(d))).versao,1); }
  finally { clock=original; }
});
test('agenda: campos inesperados e limite de uso nao gravam compromissos',async()=>{
  await assert.rejects(service.saveAppointment(request({...data(),admin:true})),{code:'invalid-argument'});
  const {hash}=require('../src/identity');
  await db.doc(`_appointment_limits/${hash('agenda-care')}`).set({count:120,until:clock+60000});
  await assert.rejects(service.saveAppointment(request(data())),{code:'resource-exhausted'});
  await db.doc(`_appointment_limits/${hash('agenda-care')}`).delete();
});
