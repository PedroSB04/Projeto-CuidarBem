'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getFirestore,Timestamp}=require('firebase-admin/firestore');
const {getAuth}=require('firebase-admin/auth');
test('CT-06 HTTP: token Auth local real confirma adiamento uma unica vez',async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.endsWith(':8180'));
  assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST?.endsWith(':9199'));
  const project='demo-cuidarbem-etapa5';
  const app=initializeApp({projectId:project},'snooze-http');
  try {
    const auth=getAuth(app),db=getFirestore(app);
    const password='Local-Only-Fixture-1234!', email='stage5-http@example.test';
    const user=await auth.createUser({email,password,emailVerified:true});
    await db.doc(`usuarios/${user.uid}`).set({id_usuario:user.uid,tipo_perfil:'Idoso',nome:'Fixture local'});
    const medId='b'.repeat(32),doseId='c'.repeat(64);
    await db.doc(`idosos/${user.uid}/medicamentos/${medId}`).set({estoque_milesimos:1000});
    await db.doc(`idosos/${user.uid}/registros_doses/${doseId}`).set({id_medicamento:medId,status:'pendente',cancelado:false,versao:1,horario_previsto:Timestamp.fromMillis(Date.now()-60000)});
    const config=JSON.parse(readFileSync(resolve(__dirname,'../../firebase.local.json'),'utf8').replace(/^\uFEFF/,''));
    assert.ok(config.FIREBASE_API_KEY);
    const login=await fetch(`http://127.0.0.1:9199/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(config.FIREBASE_API_KEY)}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});
    assert.equal(login.status,200);
    const token=(await login.json()).idToken;
    const data={elder:user.uid,doseId,opId:'d'.repeat(32),action:'adiado',snoozeNumber:1,reason:'',declaredAt:new Date().toISOString()};
    for(let n=0;n<2;n++) {
      const response=await fetch(`http://127.0.0.1:5101/${project}/us-central1/confirmDose`,{method:'POST',headers:{'Content-Type':'application/json',Authorization:`Bearer ${token}`},body:JSON.stringify({data})});
      assert.equal(response.status,200); assert.equal((await response.json()).result.status,'adiado');
    }
    assert.equal((await db.doc(`idosos/${user.uid}/registros_doses/${doseId}`).get()).data().numero_adiamentos,1);
    assert.equal((await db.doc(`idosos/${user.uid}/medicamentos/${medId}`).get()).data().estoque_milesimos,1000);
  } finally { await deleteApp(app); }
});
