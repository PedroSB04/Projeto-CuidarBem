'use strict';
const {onRequest} = require('firebase-functions/v2/https');
const {serviceStatus} = require('./src/service-status');
// Sem dados pessoais, operações de negócio ou gravações. Não publicar nesta etapa.
exports.serviceStatus = onRequest({maxInstances: 1}, serviceStatus);
