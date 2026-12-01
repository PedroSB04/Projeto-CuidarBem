'use strict';
const {test}=require('node:test');
const {readFileSync}=require('node:fs');
const {resolve}=require('node:path');
const {initializeTestEnvironment,assertFails,assertSucceeds}=require('@firebase/rules-unit-testing');
const {doc,setDoc,getDoc,getDocs,collection,updateDoc}=require('firebase/firestore');
test('agenda: somente leituras proprias/vinculadas; escrita direta e dados privados negados',async()=>{
  const env=await initializeTestEnvironment({projectId:'demo-cuidarbem-etapa7',firestore:{rules:readFileSync(resolve(__dirname,'../../firestore.rules'),'utf8')}});
  try {
    await env.withSecurityRulesDisabled(async(c)=>{
      const db=c.firestore();
      await setDoc(doc(db,'usuarios/ar-elder'),{tipo_perfil:'Idoso'});
      await setDoc(doc(db,'usuarios/ar-care'),{tipo_perfil:'Cuidador'});
      await setDoc(doc(db,'vinculos/ar-elder~ar-care'),{id_idoso:'ar-elder',id_cuidador:'ar-care',status:'ativo'});
      await setDoc(doc(db,'idosos/ar-elder/consultas_exames/test'),{descricao:'Fixture sem paciente real'});
    });
    const elder=env.authenticatedContext('ar-elder',{email_verified:true}).firestore(), care=env.authenticatedContext('ar-care',{email_verified:true}).firestore();
    for(const db of [elder,care]) {
      await assertSucceeds(getDocs(collection(db,'idosos/ar-elder/consultas_exames')));
      await assertFails(setDoc(doc(db,'idosos/ar-elder/consultas_exames/test'),{cancelada:true}));
      await assertFails(getDoc(doc(db,'_appointment_ops/private')));
    }
    for(const context of [env.unauthenticatedContext(),env.authenticatedContext('other',{email_verified:true}),env.authenticatedContext('ar-elder',{email_verified:false})]) await assertFails(getDoc(doc(context.firestore(),'idosos/ar-elder/consultas_exames/test')));
    await env.withSecurityRulesDisabled(async(c)=>updateDoc(doc(c.firestore(),'vinculos/ar-elder~ar-care'),{status:'revogado'}));
    await assertFails(getDoc(doc(care,'idosos/ar-elder/consultas_exames/test')));
  } finally { await env.cleanup(); }
});
