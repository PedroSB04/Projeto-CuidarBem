'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {Timestamp} = require('firebase-admin/firestore');
const {deadline,eligible} = require('../src/automation-records');
test('prazo maximo considera original+30 e adiamento+15 sem converter fuso',()=>{
  const t = Date.parse('2026-11-30T10:00:00Z');
  const d = {horario_previsto:Timestamp.fromMillis(t),status:'pendente'};
  assert.equal(deadline(d),t+1800000);
  assert.equal(deadline({...d,adiado_ate:Timestamp.fromMillis(t+1800000)}),t+2700000);
});
test('somente doses pendentes/adiadas nao canceladas sao elegiveis',()=>{
  for (const status of ['tomado','ignorado','atrasado']) assert.equal(eligible({status}),false);
  assert.equal(eligible({status:'pendente',cancelado:true}),false);
  assert.equal(eligible({status:'adiado'}),true);
});
