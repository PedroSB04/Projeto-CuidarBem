'use strict';
const {HttpsError}=require('firebase-functions/v2/https');
const {Timestamp}=require('firebase-admin/firestore');
const {identity,uid,fields,hash}=require('./identity');
const {integer}=require('./treatment-policy');
function phone(value) {
  if(typeof value !== 'string' || !/^\+?[0-9 ()-]{8,40}$/.test(value)) throw new HttpsError('invalid-argument','Telefone invalido.');
  const normalized=value.replace(/[ ()-]/g,'');
  if(!/^\+?[0-9]{8,15}$/.test(normalized)) throw new HttpsError('invalid-argument','Telefone invalido.');
  return normalized;
}
function createEmergencyService(db,now=Date.now) {
  async function change(request,clear) {
    const actor=identity(request),data=request.data;
    fields(data,clear?['elder','expectedVersion','opId','originActor']:['elder','expectedVersion','opId','originActor','phone']);
    if(data.originActor!==actor) throw new HttpsError('unauthenticated','Conta de origem divergente.');
    const elder=uid(data.elder),version=integer(data.expectedVersion);
    if(typeof data.opId!=='string' || !/^[a-f0-9]{32}$/.test(data.opId)) throw new HttpsError('invalid-argument','Operacao invalida.');
    const number=clear?null:phone(data.phone),fingerprint=hash(JSON.stringify([elder,version,clear,number]));
    const limitRef=db.doc(`_emergency_limits/${hash(actor)}`);
    await db.runTransaction(async(tx)=>{
      const old=(await tx.get(limitRef)).data();
      const value=old && old.until>now()?old:{count:0,until:now()+60000};
      if(value.count>=60) throw new HttpsError('resource-exhausted','Aguarde antes de tentar novamente.');
      tx.set(limitRef,{...value,count:value.count+1});
    });
    return db.runTransaction(async(tx)=>{
      const [user,patient]=await tx.getAll(db.doc(`usuarios/${actor}`),db.doc(`usuarios/${elder}`));
      const ownElder=actor===elder && user.data()?.tipo_perfil==='Idoso';
      if(patient.data()?.tipo_perfil!=='Idoso' || (!clear && ownElder)) throw new HttpsError('permission-denied','Sem acesso.');
      if(!ownElder) {
        const link=(await tx.get(db.doc(`vinculos/${elder}~${actor}`))).data();
        if(user.data()?.tipo_perfil!=='Cuidador' || link?.status!=='ativo' || link.id_idoso!==elder || link.id_cuidador!==actor) throw new HttpsError('permission-denied','Vinculo indisponivel.');
      }
      if(!clear && (typeof user.data().nome!=='string' || !user.data().nome.trim() || user.data().nome.length>100)) throw new HttpsError('failed-precondition','Perfil indisponivel.');
      const operation=db.doc(`_emergency_ops/${actor}~${data.opId}`),op=await tx.get(operation);
      if(op.exists) {
        if(op.data().fingerprint!==fingerprint) throw new HttpsError('failed-precondition','Operacao reutilizada.');
        return op.data().result;
      }
      const ref=db.doc(`idosos/${elder}/configuracoes/emergencia`),old=(await tx.get(ref)).data();
      if((old?.versao || 0)!==version) throw new HttpsError('failed-precondition','Contato alterado. Atualize antes de continuar.');
      const at=Timestamp.fromMillis(now());
      tx.set(ref,{id_idoso:elder,ativo:!clear,cuidador_uid:clear?null:actor,nome:clear?null:user.data().nome,telefone:number,versao:version+1,autor_uid:actor,atualizado_em:at});
      tx.create(db.collection(`idosos/${elder}/auditoria`).doc(),{acao:clear?'clearEmergencyContact':'saveEmergencyContact',versao:version+1,autor_uid:actor,criado_em:at});
      const result={ok:true,versao:version+1};
      tx.create(operation,{fingerprint,result,recebido_em:at});
      return result;
    });
  }
  return {saveEmergencyContact:(r)=>change(r,false),clearEmergencyContact:(r)=>change(r,true)};
}
module.exports={createEmergencyService,phone};
