'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {appointment}=require('../src/appointments');
const clock=Date.parse('2026-12-01T12:00:00Z');
const plan=()=>({tipo:'consulta',descricao:'Consulta ficticia',local:'Local de teste',especialidade:'',data_hora:'2026-12-04T13:00:00Z',horario_local:'2026-12-04T10:00',fuso:'America/Sao_Paulo',requer_jejum:false,instrucoes_jejum:'',inicio_jejum:null,avisos_jejum:[]});
test('CT-09: valida instante, horario civil e fuso sem reinterpretar datas',()=>{
  assert.equal(appointment(plan(),clock).data_hora.toMillis(),Date.parse(plan().data_hora));
  for(const change of [{fuso:'invalido'},{horario_local:'2026-12-04T11:00'},{data_hora:'2026-02-30T13:00:00Z'},{data_hora:'2026-12-04T13:00:00+00:00'},{data_hora:'2026-12-01T12:00:00Z'},{data_hora:'2026-12-04T13:00:01Z'},{admin:true}]) assert.throws(()=>appointment({...plan(),...change},clock));
});
test('CT-10: jejum exige informacao explicita e todos os avisos anteriores ao exame',()=>{
  const data={...plan(),tipo:'exame',requer_jejum:true,instrucoes_jejum:'Orientacao ficticia fornecida pelo responsavel',inicio_jejum:'2026-12-04T01:00:00Z',avisos_jejum:['2026-12-03T23:00:00Z','2026-12-04T09:00:00Z']};
  assert.equal(appointment(data,clock).avisos_jejum.length,2);
  for(const change of [{tipo:'consulta'},{instrucoes_jejum:''},{inicio_jejum:null},{inicio_jejum:data.data_hora},{avisos_jejum:[data.data_hora]},{avisos_jejum:['2026-12-04T14:00:00Z']},{avisos_jejum:[data.inicio_jejum,data.inicio_jejum]},{avisos_jejum:[...data.avisos_jejum,data.inicio_jejum]}]) assert.throws(()=>appointment({...data,...change},clock));
  assert.throws(()=>appointment({...plan(),instrucoes_jejum:'Jejum de texto livre nao ativa preparo'},clock));
});
module.exports={plan};
