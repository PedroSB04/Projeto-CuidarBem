'use strict';
const {test}=require('node:test'), assert=require('node:assert/strict');
const {createTaskTransport}=require('../src/task-transport');
const options={id:'fixture',scheduleTime:new Date('2026-11-30T12:00:00Z')};
test('transporte de producao usa Admin e recusa configuracao ambigua',async()=>{
  let calls=0;
  const enqueue=createTaskTransport({env:{},projectId:'demo-fixture',getQueue:()=>({enqueue:async()=>calls++})});
  await enqueue({},options); assert.equal(calls,1);
  await assert.rejects(createTaskTransport({env:{CLOUD_TASKS_EMULATOR_HOST:'localhost:1'},projectId:'demo-fixture',getQueue:()=>{throw new Error();}})({},options));
});
test('transporte local recusa host externo e mapeia conflito de tarefa',async()=>{
  let calls=0;
  const config={projectId:'demo-fixture',getQueue:()=>{throw new Error('Unexpected cloud SDK');},env:{FUNCTIONS_EMULATOR:'true',FIRESTORE_EMULATOR_HOST:'127.0.0.1:8180',CLOUD_TASKS_EMULATOR_HOST:'example.com:8080'},request:async()=>{calls++;return {ok:false,status:409};}};
  await assert.rejects(createTaskTransport(config)({},options)); assert.equal(calls,0);
  await assert.rejects(createTaskTransport({...config,env:{...config.env,CLOUD_TASKS_EMULATOR_HOST:'127.0.0.1:9499'}})({},options),{code:'functions/task-already-exists'});
  assert.equal(calls,1);
});
