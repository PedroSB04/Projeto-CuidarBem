'use strict';
const {test} = require('node:test');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, getDocs, collection, query, where} = require('firebase/firestore');
test('regras isolam perfis e consultas de vinculos; todas as mutacoes e convites privados negados', async () => {
  const env = await initializeTestEnvironment({projectId: 'demo-cuidarbem', firestore: {rules: readFileSync(resolve(__dirname, '../../firestore.rules'), 'utf8')}});
  try {
    await env.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'usuarios/rule-owner'), {tipo_perfil: 'Idoso'});
      await setDoc(doc(context.firestore(), 'vinculos/rule-owner~rule-caregiver'), {id_idoso: 'rule-owner', id_cuidador: 'rule-caregiver', status: 'ativo'});
    });
    const owner = env.authenticatedContext('rule-owner', {email_verified: true}).firestore();
    const other = env.authenticatedContext('rule-other', {email_verified: true}).firestore();
    const caregiver = env.authenticatedContext('rule-caregiver', {email_verified: true}).firestore();
    const unverified = env.authenticatedContext('rule-owner', {email_verified: false}).firestore();
    await assertSucceeds(getDoc(doc(owner, 'usuarios/rule-owner')));
    await assertFails(getDoc(doc(unverified, 'usuarios/rule-owner')));
    await assertFails(getDoc(doc(other, 'usuarios/rule-owner')));
    await assertFails(getDocs(collection(owner, 'usuarios')));
    await assertSucceeds(getDocs(query(collection(owner, 'vinculos'), where('id_idoso', '==', 'rule-owner'))));
    await assertSucceeds(getDocs(query(collection(caregiver, 'vinculos'), where('id_cuidador', '==', 'rule-caregiver'))));
    await assertFails(getDoc(doc(caregiver, 'usuarios/rule-owner')));
    await assertFails(getDocs(query(collection(owner, 'vinculos'), where('id_idoso', '==', 'rule-other'))));
    await assertFails(getDocs(collection(owner, 'vinculos')));
    await assertFails(getDoc(doc(other, 'vinculos/rule-owner~rule-caregiver')));
    for (const path of ['usuarios/rule-owner', 'vinculos/rule-owner~rule-caregiver', '_invites/secret', '_limits/private', 'idosos/rule-owner/medicamentos/item']) {
      await assertFails(setDoc(doc(owner, path), {tipo_perfil: 'Cuidador', status: 'ativo'}));
    }
    await assertFails(getDoc(doc(owner, '_invites/secret')));
  } finally { await env.cleanup(); }
});
