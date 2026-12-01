'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {getAuth}=require('firebase-admin/auth');
test('SOS HTTP: apenas configurar contato, token Auth local real, anonimato e escrita forjada recusados',async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.endsWith(':8180'));
  assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST?.endsWith(':9199'));
  const project='demo-cuidarbem-etapa8',app=initializeApp({projectId:project},'sos-http');
  try {
    const auth=getAuth(app),db=getFirestore(app),email='sos-http@example.test',password='Fixture-local-apenas-1234!';
    const user=await auth.createUser({email,password,emailVerified:true});
    await db.doc(`usuarios/${user.uid}`).set({tipo_perfil:'Cuidador',nome:'Cuidador ficticio'});
    await db.doc('usuarios/http-sos-elder').set({tipo_perfil:'Idoso',nome:'Idoso ficticio'});
    await db.doc(`vinculos/http-sos-elder~${user.uid}`).set({id_idoso:'http-sos-elder',id_cuidador:user.uid,status:'ativo'});
    const config=JSON.parse(readFileSync(resolve(__dirname,'../../firebase.local.json'),'utf8').replace(/^\uFEFF/,''));
    assert.ok(config.FIREBASE_API_KEY);
    const login=await fetch(`http://127.0.0.1:9199/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(config.FIREBASE_API_KEY)}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});
    assert.equal(login.status,200);const token=(await login.json()).idToken;
    async function call(name,data,authenticated=true) {
      return fetch(`http://127.0.0.1:5101/${project}/us-central1/${name}`,{method:'POST',headers:{'Content-Type':'application/json',...(authenticated?{Authorization:`Bearer ${token}`}:{})},body:JSON.stringify({data})});
    }
    const d={elder:'http-sos-elder',originActor:user.uid,expectedVersion:0,opId:'1'.repeat(32),phone:'+12025550123'};
    assert.equal((await call('saveEmergencyContact',d,false)).status,401);
    assert.equal((await call('saveEmergencyContact',{...d,cuidador_uid:'forged'})).status,400);
    for(let n=0;n<2;n++) {
      const r=await call('saveEmergencyContact',d);assert.equal(r.status,200);assert.equal((await r.json()).result.versao,1);
    }
    const cleared=await call('clearEmergencyContact',{elder:d.elder,originActor:user.uid,opId:'2'.repeat(32),expectedVersion:1});
    assert.equal(cleared.status,200);assert.equal((await db.doc(`idosos/${d.elder}/configuracoes/emergencia`).get()).data().telefone,null);
  } finally { await deleteApp(app); }
});
