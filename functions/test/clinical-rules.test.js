'use strict';
const {test} = require('node:test');
const {readFileSync} = require('node:fs');
const {resolve} = require('node:path');
const {initializeTestEnvironment, assertFails, assertSucceeds} = require('@firebase/rules-unit-testing');
const {doc, setDoc, getDoc, getDocs, collection, updateDoc} = require('firebase/firestore');
test('regras clinicas: leitura com vinculo vigente; mutacoes, operacoes privadas e terceiros negados', async () => {
  const env = await initializeTestEnvironment({projectId:'demo-cuidarbem',firestore:{rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  try {
    await env.withSecurityRulesDisabled(async (c) => {
      const db=c.firestore();
      await setDoc(doc(db,'usuarios/cr-elder'),{tipo_perfil:'Idoso'});
      await setDoc(doc(db,'usuarios/cr-care'),{tipo_perfil:'Cuidador'});
      await setDoc(doc(db,'vinculos/cr-elder~cr-care'),{id_idoso:'cr-elder',id_cuidador:'cr-care',status:'ativo'});
      await setDoc(doc(db,'idosos/cr-elder/medicamentos/test'),{nome_remedio:'Dado teste'});
    });
    const elder=env.authenticatedContext('cr-elder',{email_verified:true}).firestore();
    const care=env.authenticatedContext('cr-care',{email_verified:true}).firestore();
    for (const db of [elder,care]) {
      await assertSucceeds(getDocs(collection(db,'idosos/cr-elder/medicamentos')));
      await assertFails(setDoc(doc(db,'idosos/cr-elder/medicamentos/test'),{estoque_milesimos:999}));
      await assertFails(getDoc(doc(db,'idosos/cr-elder/operacoes/private')));
    }
    for (const context of [env.unauthenticatedContext(), env.authenticatedContext('cr-other',{email_verified:true}),env.authenticatedContext('cr-elder',{email_verified:false})]) await assertFails(getDoc(doc(context.firestore(),'idosos/cr-elder/medicamentos/test')));
    await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(),'vinculos/cr-elder~cr-care'),{status:'revogado'}));
    await assertFails(getDoc(doc(care,'idosos/cr-elder/medicamentos/test')));
    await env.withSecurityRulesDisabled(async (c) => updateDoc(doc(c.firestore(),'vinculos/cr-elder~cr-care'),{status:'ativo',id_idoso:'forged'}));
    await assertFails(getDoc(doc(care,'idosos/cr-elder/medicamentos/test')));
  } finally { await env.cleanup(); }
});
