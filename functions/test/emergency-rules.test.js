'use strict';
const {test}=require('node:test');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,updateDoc}=require('firebase/firestore');
test('SOS: contato privado de proprio/vinculado, nenhuma escrita direta, revogacao e terceiros negados',async()=>{
  const env=await initializeTestEnvironment({projectId:'demo-cuidarbem-etapa8',firestore:{rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  try {
    await env.withSecurityRulesDisabled(async(c)=>{
      const db=c.firestore();
      await setDoc(doc(db,'usuarios/sr-elder'),{tipo_perfil:'Idoso'});await setDoc(doc(db,'usuarios/sr-care'),{tipo_perfil:'Cuidador'});
      await setDoc(doc(db,'vinculos/sr-elder~sr-care'),{id_idoso:'sr-elder',id_cuidador:'sr-care',status:'ativo'});
      await setDoc(doc(db,'idosos/sr-elder/configuracoes/emergencia'),{ativo:false,versao:1});
    });
    const elder=env.authenticatedContext('sr-elder',{email_verified:true}).firestore(),care=env.authenticatedContext('sr-care',{email_verified:true}).firestore();
    for(const db of [elder,care]) {
      await assertSucceeds(getDoc(doc(db,'idosos/sr-elder/configuracoes/emergencia')));
      await assertFails(setDoc(doc(db,'idosos/sr-elder/configuracoes/emergencia'),{ativo:true}));
      await assertFails(getDoc(doc(db,'idosos/sr-elder/configuracoes/outro_segredo')));
      await assertFails(getDoc(doc(db,'_emergency_ops/private')));
    }
    for(const context of [env.unauthenticatedContext(),env.authenticatedContext('third',{email_verified:true}),env.authenticatedContext('sr-elder',{email_verified:false})]) await assertFails(getDoc(doc(context.firestore(),'idosos/sr-elder/configuracoes/emergencia')));
    await env.withSecurityRulesDisabled(async(c)=>updateDoc(doc(c.firestore(),'vinculos/sr-elder~sr-care'),{status:'revogado'}));
    await assertFails(getDoc(doc(care,'idosos/sr-elder/configuracoes/emergencia')));
  } finally { await env.cleanup(); }
});
