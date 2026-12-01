'use strict';
const {onRequest} = require('firebase-functions/v2/https');
const {serviceStatus} = require('./src/service-status');
const {initializeApp, getApps} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {createIdentityService} = require('./src/identity');
if (!getApps().length) initializeApp();
const identity = createIdentityService(getFirestore());
const clinical = require('./src/clinical').createClinicalService(getFirestore());
const appointments = require('./src/appointments').createAppointmentService(getFirestore());
const {onCall} = require('firebase-functions/v2/https');
const emergency = require('./src/emergency').createEmergencyService(getFirestore());
for (const name of ['saveEmergencyContact','clearEmergencyContact']) {
  exports[name]=onCall({maxInstances:2,enforceAppCheck:process.env.FUNCTIONS_EMULATOR !== 'true'},emergency[name]);
}
for (const name of ['saveAppointment','cancelAppointment']) {
  exports[name] = onCall({maxInstances:2,enforceAppCheck:process.env.FUNCTIONS_EMULATOR !== 'true'},appointments[name]);
}
for (const name of ['createProfile', 'issueInvite', 'redeemInvite', 'revokeLink']) {
  exports[name] = onCall({maxInstances: 2, enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== 'true'}, identity[name]);
}
// Sem dados pessoais, operações de negócio ou gravações. Não publicar nesta etapa.
for (const name of ['saveTreatment','archiveTreatment','refreshDoseWindow','stockMovement','confirmDose']) {
  exports[name] = onCall({maxInstances: 2, enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== 'true'}, clinical[name]);
}
exports.serviceStatus = onRequest({maxInstances: 1}, serviceStatus);

const {onTaskDispatched} = require('firebase-functions/v2/tasks');
const {onDocumentWritten, onDocumentCreated} = require('firebase-functions/v2/firestore');
const {onSchedule} = require('firebase-functions/v2/scheduler');
const {getFunctions} = require('firebase-admin/functions');
const {getMessaging} = require('firebase-admin/messaging');
const {createAutomation} = require('./src/automation');
const worker = createAutomation(getFirestore(), {
  enqueue: require('./src/task-transport').createTaskTransport({getQueue:()=>getFunctions().taskQueue('checkDoseDeadline'),projectId:getFirestore().projectId}),
  renew: clinical.renewWindowInternal,
  send: async (token, event) => {
    // Não há emulador FCM; nunca enviar para serviços reais em modo local.
    if (process.env.FUNCTIONS_EMULATOR === 'true') throw new Error('FCM requires cloud validation');
    await getMessaging().send({token, notification:{title:'CuidarBem: novo aviso',body:'Há uma atualização no acompanhamento. Abra o aplicativo.'},
      data:{event}, android:{priority:'high',ttl:900000,notification:{channelId:'care_updates',tag:event,visibility:'private'}},
      apns:{headers:{'apns-priority':'10','apns-collapse-id':event,'apns-expiration':String(Math.floor(Date.now()/1000)+900)}}});
  },
});
exports.updateDevice = onCall({maxInstances:2,enforceAppCheck:process.env.FUNCTIONS_EMULATOR !== 'true'},require('./src/devices').createDeviceService(getFirestore()));
exports.checkDoseDeadline = onTaskDispatched({region:'us-central1',invoker:'private',maxInstances:2,retryConfig:{maxAttempts:10,minBackoffSeconds:30},rateLimits:{maxConcurrentDispatches:5}},async (request) => { await worker.checkDose(request.data); });
exports.scheduleDose = onDocumentWritten({document:'_task_outbox/{id}',region:'us-central1',retry:true,maxInstances:2},async (event) => {
  if (event.data?.after.data()?.state === 'pending') await worker.schedule(event.params.id);
});
exports.expandAlert = onDocumentCreated({document:'_alert_events/{id}',region:'us-central1',retry:true,maxInstances:2},async (event) => { await worker.expand(event.params.id); });
exports.deliverAlert = onDocumentCreated({document:'_push_outbox/{id}',region:'us-central1',retry:true,maxInstances:2},async (event) => { await worker.deliver(event.params.id); });
exports.reconcileCare = onSchedule({schedule:'every 5 minutes',region:'us-central1',maxInstances:1,timeoutSeconds:540},async () => { await worker.reconcile(); });
// Rota apenas no processo do emulador. Não faz parte dos exports em nuvem.
if (process.env.FUNCTIONS_EMULATOR === 'true') {
  exports.localReconcileCare = onRequest({maxInstances:1,timeoutSeconds:540},async (request,response) => {
    if (request.method !== 'POST') { response.sendStatus(405); return; }
    try { await worker.reconcile(); response.json({ok:true}); }
    catch (_) { response.status(503).json({ok:false}); }
  });
}
