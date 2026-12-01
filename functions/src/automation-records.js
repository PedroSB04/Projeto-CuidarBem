'use strict';
const {hash} = require('./identity');
const {Timestamp} = require('firebase-admin/firestore');
const deadline = (dose) => Math.max(dose.horario_previsto.toMillis() + 1800000, dose.adiado_ate ? dose.adiado_ate.toMillis() + 900000 : 0);
const eligible = (dose) => dose && !dose.cancelado && ['pendente','adiado'].includes(dose.status);
function taskRecord(tx, db, elder, doseId, dose) {
  if (!eligible(dose)) return;
  const id = hash(`dose|${elder}|${doseId}|${dose.versao}`);
  tx.set(db.doc(`_task_outbox/${id}`), {elder, doseId, version: dose.versao, due: deadline(dose), state: 'pending', retry_at: Timestamp.fromMillis(0)});
}
function stockEvent(tx, db, elder, medId, episode, at) {
  const id = hash(`stock|${elder}|${medId}|${episode}`);
  tx.set(db.doc(`_alert_events/${id}`), {elder, source: medId, episode, kind: 'stock', state: 'pending', created_at: at});
}
module.exports = {deadline, eligible, taskRecord, stockEvent};
