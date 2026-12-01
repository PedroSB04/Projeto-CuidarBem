'use strict';
const {test,before,after}=require('node:test');
const assert=require('node:assert/strict');
const {randomBytes}=require('node:crypto');
const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {createEmergencyService}=require('../src/emergency');
const {createIdentityService}=require('../src/identity');
let app,db,service,identity;
const project='demo-cuidarbem-etapa8',id=()=>randomBytes(16).toString('hex');
const req=(data,actor='sos-care')=>({auth:{uid:actor,token:{email_verified:true}},data:{...data,originActor:actor}});
const data=(expectedVersion=0)=>({elder:'sos-elder',expectedVersion,opId:id(),phone:'+12025550123'});
before(async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.endsWith(':8180'));
  app=initializeApp({projectId:project},'sos-tests');db=getFirestore(app);service=createEmergencyService(db);identity=createIdentityService(db);
  for(const [uid,perfil] of [['sos-elder','Idoso'],['sos-care','Cuidador'],['sos-other','Cuidador']]) await db.doc(`usuarios/${uid}`).set({tipo_perfil:perfil,nome:'Fixture de contato'});
  for(const care of ['sos-care','sos-other']) await db.doc(`vinculos/sos-elder~${care}`).set({id_idoso:'sos-elder',id_cuidador:care,status:'ativo'});
});
after(async()=>deleteApp(app));
test('SOS: contato deriva identidade, replay e concorrencia preservam versao',async()=>{
  const d=data(),result=await service.saveEmergencyContact(req(d));
  assert.equal(result.versao,1);assert.deepEqual(await service.saveEmergencyContact(req(d)),result);
  await assert.rejects(service.saveEmergencyContact(req({...d,phone:'+12025550124'})),{code:'failed-precondition'});
  const writes=await Promise.allSettled(['+12025550124','+12025550125'].map((phone)=>service.saveEmergencyContact(req({...data(1),phone}))));
  assert.equal(writes.filter((r)=>r.status==='fulfilled').length,1);
  const contact=(await db.doc('idosos/sos-elder/configuracoes/emergencia').get()).data();
  assert.equal(contact.cuidador_uid,'sos-care');assert.equal(contact.nome,'Fixture de contato');assert.equal(contact.versao,2);
});
test('SOS: campos forjados, origem, email e idoso nao cadastram contato',async()=>{
  await assert.rejects(service.saveEmergencyContact(req(data(2),'sos-elder')),{code:'permission-denied'});
  await assert.rejects(service.saveEmergencyContact(req({...data(2),cuidador_uid:'sos-other'})),{code:'invalid-argument'});
  await assert.rejects(service.saveEmergencyContact({...req(data(2)),auth:null}),{code:'unauthenticated'});
  await assert.rejects(service.saveEmergencyContact({...req(data(2)),auth:{uid:'sos-care',token:{email_verified:false}}}),{code:'permission-denied'});
  await assert.rejects(service.saveEmergencyContact({...req(data(2)),data:{...req(data(2)).data,originActor:'sos-other'}}),{code:'unauthenticated'});
});
test('SOS: revogar contato principal limpa telefone atomicamente e recusa replay',async()=>{
  const d=data(2);await service.saveEmergencyContact(req(d));
  await identity.revokeLink({auth:req({}).auth,data:{link:'sos-elder~sos-care'}});
  const contact=(await db.doc('idosos/sos-elder/configuracoes/emergencia').get()).data();
  assert.equal(contact.ativo,false);assert.equal(contact.telefone,null);assert.equal(contact.cuidador_uid,null);assert.equal(contact.versao,4);
  await assert.rejects(service.saveEmergencyContact(req(d)),{code:'permission-denied'});
});
test('SOS: outro cuidador define principal; idoso pode remover sem alterar perfis',async()=>{
  await service.saveEmergencyContact(req(data(4),'sos-other'));
  await db.doc('vinculos/sos-elder~sos-care').update({status:'ativo'});
  await identity.revokeLink({auth:req({}).auth,data:{link:'sos-elder~sos-care'}});
  assert.equal((await db.doc('idosos/sos-elder/configuracoes/emergencia').get()).data().ativo,true);
  const d={elder:'sos-elder',expectedVersion:5,opId:id()};
  await service.clearEmergencyContact(req(d,'sos-elder'));await service.clearEmergencyContact(req(d,'sos-elder'));
  assert.equal((await db.doc('idosos/sos-elder/configuracoes/emergencia').get()).data().telefone,null);
});
