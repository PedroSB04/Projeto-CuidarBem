'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeApp,deleteApp}=require('firebase-admin/app');
const {getFirestore}=require('firebase-admin/firestore');
const {getAuth}=require('firebase-admin/auth');
test('CT-09 HTTP: token Auth real do emulador salva/cancela e recusa chamada anonima',async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.endsWith(':8180'));
  assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST?.endsWith(':9199'));
  const project=process.env.GCLOUD_PROJECT || 'demo-cuidarbem-etapa7';
  assert.ok(project.startsWith('demo-'));
  const app=initializeApp({projectId:project},'agenda-http');
  try {
    const auth=getAuth(app),db=getFirestore(app),email='agenda-http@example.test',password='Fixture-local-apenas-1234!';
    const user=await auth.createUser({email,password,emailVerified:true});
    await db.doc(`usuarios/${user.uid}`).set({tipo_perfil:'Cuidador'});
    await db.doc('usuarios/http-agenda-elder').set({tipo_perfil:'Idoso'});
    await db.doc(`vinculos/http-agenda-elder~${user.uid}`).set({id_idoso:'http-agenda-elder',id_cuidador:user.uid,status:'ativo'});
    const config=JSON.parse(readFileSync(resolve(__dirname,'../../firebase.local.json'),'utf8').replace(/^\uFEFF/,''));
    assert.ok(config.FIREBASE_API_KEY,'Configuracao local real necessaria para este roteiro HTTP.');
    const login=await fetch(`http://127.0.0.1:9199/identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${encodeURIComponent(config.FIREBASE_API_KEY)}`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({email,password,returnSecureToken:true})});
    assert.equal(login.status,200);const token=(await login.json()).idToken;
    async function call(name,data,authenticated=true) {
      return fetch(`http://127.0.0.1:5101/${project}/us-central1/${name}`,{method:'POST',headers:{'Content-Type':'application/json',...(authenticated?{Authorization:`Bearer ${token}`}:{})},body:JSON.stringify({data})});
    }
    const day=new Date(Date.now()+3*86400000);day.setUTCHours(13,0,0,0);
    const data={elder:'http-agenda-elder',appointmentId:'7'.repeat(32),opId:'8'.repeat(32),originActor:user.uid,expectedVersion:0,appointment:{tipo:'consulta',descricao:'Demonstracao HTTP',local:'Local ficticio',especialidade:'',data_hora:day.toISOString(),horario_local:day.toISOString().slice(0,10)+'T10:00',fuso:'America/Sao_Paulo',requer_jejum:false,instrucoes_jejum:'',inicio_jejum:null,avisos_jejum:[]}};
    assert.equal((await call('saveAppointment',data,false)).status,401);
    for(let n=0;n<2;n++) { const r=await call('saveAppointment',data);assert.equal(r.status,200);assert.equal((await r.json()).result.versao,1); }
    const canceled=await call('cancelAppointment',{elder:data.elder,appointmentId:data.appointmentId,opId:'9'.repeat(32),originActor:user.uid,expectedVersion:1});
    assert.equal(canceled.status,200);assert.equal((await db.doc(`idosos/${data.elder}/consultas_exames/${data.appointmentId}`).get()).data().cancelada,true);
  } finally { await deleteApp(app); }
});
