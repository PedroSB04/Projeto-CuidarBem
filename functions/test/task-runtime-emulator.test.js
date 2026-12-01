'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
const {initializeApp,deleteApp} = require('firebase-admin/app');
const {getFirestore,Timestamp} = require('firebase-admin/firestore');
const {hash} = require('../src/identity');
test('CT-07 transporte local: trigger Firestore -> Tasks emulado -> handler de atraso', {timeout:90000}, async()=>{
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST);
  const project=process.env.GCLOUD_PROJECT || 'demo-cuidarbem-etapa6';
  assert.ok(project.startsWith('demo-'));
  const app=initializeApp({projectId:project},'task-runtime'); const db=getFirestore(app);
  const elder=`runtime-${randomBytes(6).toString('hex')}`, doseId=hash(elder), key=hash(`dose|${elder}|${doseId}|1`);
  try {
    await db.doc(`usuarios/${elder}`).set({tipo_perfil:'Idoso'});
    await db.doc(`idosos/${elder}/registros_doses/${doseId}`).set({status:'pendente',versao:1,cancelado:false,horario_previsto:Timestamp.fromMillis(Date.now()-31*60000)});
    await db.doc(`_task_outbox/${key}`).set({elder,doseId,version:1,due:Date.now()-60000,state:'pending',retry_at:Timestamp.fromMillis(0)});
    const end=Date.now()+75000;
    while(Date.now()<end) {
      if ((await db.doc(`idosos/${elder}/registros_doses/${doseId}`).get()).data().status==='atrasado') break;
      await new Promise(resolve=>setTimeout(resolve,500));
    }
    assert.equal((await db.doc(`idosos/${elder}/registros_doses/${doseId}`).get()).data().status,'atrasado');
    assert.equal((await db.doc(`_task_outbox/${key}`).get()).data().state,'queued');
    assert.equal((await db.doc(`idosos/${elder}/alertas_doses/${doseId}`).get()).data().ativo,true);
    const response = await fetch(`http://127.0.0.1:5101/${project}/us-central1/localReconcileCare`,{method:'POST',signal:AbortSignal.timeout(30000)});
    assert.equal(response.status,200);
    assert.deepEqual(await response.json(),{ok:true});
  } finally { await deleteApp(app); }
});
