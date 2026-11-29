'use strict';
const {onRequest} = require('firebase-functions/v2/https');
const {serviceStatus} = require('./src/service-status');
const {initializeApp, getApps} = require('firebase-admin/app');
const {getFirestore} = require('firebase-admin/firestore');
const {createIdentityService} = require('./src/identity');
if (!getApps().length) initializeApp();
const identity = createIdentityService(getFirestore());
const {onCall} = require('firebase-functions/v2/https');
for (const name of ['createProfile', 'issueInvite', 'redeemInvite', 'revokeLink']) {
  exports[name] = onCall({maxInstances: 2, enforceAppCheck: process.env.FUNCTIONS_EMULATOR !== 'true'}, identity[name]);
}
// Sem dados pessoais, operações de negócio ou gravações. Não publicar nesta etapa.
exports.serviceStatus = onRequest({maxInstances: 1}, serviceStatus);
