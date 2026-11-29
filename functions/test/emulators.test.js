'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const {initializeTestEnvironment, assertFails} = require('@firebase/rules-unit-testing');
const {doc, getDoc, setDoc, getDocs, collection} = require('firebase/firestore');

test('Firestore bloqueia leituras, listagens e gravacoes em todas as areas', async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Executar apenas no emulador');
  const env = await initializeTestEnvironment({projectId: 'demo-cuidarbem', firestore: {
    rules: readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8'),
  }});
  try {
    await env.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'usuarios/owner'), {nome: 'Fixture de teste'});
    });
    for (const context of [env.unauthenticatedContext(), env.authenticatedContext('owner'), env.authenticatedContext('other')]) {
      const db = context.firestore();
      for (const path of ['usuarios/owner', 'vinculos/pair', 'idosos/owner/medicamentos/item', 'usuarios/owner/instalacoes/device']) {
        await assertFails(getDoc(doc(db, path)));
        await assertFails(setDoc(doc(db, path), {tentativa: true}));
      }
      await assertFails(getDocs(collection(db, 'usuarios')));
    }
  } finally { await env.cleanup(); }
});
test('Function executa no servidor local', async () => {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST, 'Executar apenas pelo script local');
  const response = await fetch('http://127.0.0.1:5001/demo-cuidarbem/us-central1/serviceStatus');
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), {service: 'cuidarbem', status: 'ready'});
});
