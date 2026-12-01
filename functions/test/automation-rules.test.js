'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const fs=require('node:fs');
const {initializeTestEnvironment,assertSucceeds,assertFails} = require('@firebase/rules-unit-testing');
const {doc,getDoc,setDoc} = require('firebase/firestore');
test('alertas exigem vinculo ativo; tokens/outboxes/cursores nao sao acessiveis a clientes',async()=>{
  const [host,port]=process.env.FIRESTORE_EMULATOR_HOST.split(':');
  const env=await initializeTestEnvironment({projectId:'demo-cb-stage6-rules',firestore:{host,port:Number(port),rules:fs.readFileSync('firestore.rules','utf8')}});
  try {
    await env.withSecurityRulesDisabled(async context=>{
      const db=context.firestore();
      for(const [id,tipo] of [['elder','Idoso'],['care','Cuidador'],['stranger','Cuidador']]) await setDoc(doc(db,'usuarios',id),{tipo_perfil:tipo});
      await setDoc(doc(db,'vinculos','elder~care'),{id_idoso:'elder',id_cuidador:'care',status:'ativo'});
      await setDoc(doc(db,'idosos/elder/alertas_doses/dose'),{ativo:true});
      for(const name of ['_devices','_token_owners','_task_outbox','_push_outbox','_alert_events','_worker_state']) await setDoc(doc(db,name,'fixture'),{private:true});
    });
    const elder=env.authenticatedContext('elder',{email_verified:true}).firestore();
    const care=env.authenticatedContext('care',{email_verified:true}).firestore();
    const stranger=env.authenticatedContext('stranger',{email_verified:true}).firestore();
    await assertSucceeds(getDoc(doc(elder,'idosos/elder/alertas_doses/dose')));
    await assertSucceeds(getDoc(doc(care,'idosos/elder/alertas_doses/dose')));
    await assertFails(getDoc(doc(stranger,'idosos/elder/alertas_doses/dose')));
    await assertFails(setDoc(doc(care,'idosos/elder/alertas_doses/dose'),{ativo:false}));
    for(const name of ['_devices','_token_owners','_task_outbox','_push_outbox','_alert_events','_worker_state']) {
      await assertFails(getDoc(doc(care,name,'fixture'))); await assertFails(setDoc(doc(care,name,'fixture'),{private:false}));
    }
    await env.withSecurityRulesDisabled(context=>setDoc(doc(context.firestore(),'vinculos','elder~care'),{id_idoso:'elder',id_cuidador:'care',status:'revogado'}));
    await assertFails(getDoc(doc(care,'idosos/elder/alertas_doses/dose')));
    assert.ok(true);
  } finally { await env.cleanup(); }
});
