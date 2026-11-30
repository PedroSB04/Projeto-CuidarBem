'use strict';
// Fixtures exclusivamente locais. Nenhuma conta ou credencial de produção.
const assert = require('node:assert/strict');
const {initializeApp, deleteApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore} = require('firebase-admin/firestore');
const {createClinicalService} = require('../src/clinical');
async function main() {
  assert.ok(process.env.FIRESTORE_EMULATOR_HOST?.startsWith('127.0.0.1:'));
  assert.ok(process.env.FIREBASE_AUTH_EMULATOR_HOST?.startsWith('127.0.0.1:'));
  const app = initializeApp({projectId:'demo-cuidarbem'},'android-fixtures');
  try {
    const db=getFirestore(app), auth=getAuth(app);
    for (const [uid,role] of [['ct4-elder','Idoso'],['ct4-care1','Cuidador'],['ct4-care2','Cuidador']]) {
      await auth.createUser({uid,email:`${uid}@example.test`,password:'Local-Fixture-Only-1234!',emailVerified:true});
      await db.doc(`usuarios/${uid}`).set({id_usuario:uid,nome:`Teste ${role}`,tipo_perfil:role});
      if (role==='Cuidador') await db.doc(`vinculos/ct4-elder~${uid}`).set({id_idoso:'ct4-elder',id_cuidador:uid,nome_idoso:'Teste Idoso',nome_cuidador:'Teste Cuidador',status:'ativo'});
    }
    await createClinicalService(db).saveTreatment({auth:{uid:'ct4-care1',token:{email_verified:true}},data:{elder:'ct4-elder',medId:'a'.repeat(32),expectedVersion:0,treatment:{nome_remedio:'Medicamento de teste local',dosagem:'Conforme receita de teste',instrucoes_uso:'Fixture sem uso clinico',unidade_estoque:'comprimido',consumo_milesimos:500,estoque_minimo_milesimos:500,estoque_inicial_milesimos:2000,horarios:['00:00','08:00','16:00','23:59'],dias:[1,2,3,4,5,6,7],inicio:'2026-01-01',fim:null,fuso:'Etc/UTC'}}});
    console.log('Fixtures Android da etapa 4 preparadas somente nos servidores locais.');
  } finally { await deleteApp(app); }
}
main().catch(() => { console.error('Falha ao preparar fixtures locais.'); process.exitCode=1; });
