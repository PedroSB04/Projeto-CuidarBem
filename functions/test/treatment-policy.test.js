'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {treatment, windowOccurrences, integer} = require('../src/treatment-policy');
const sample = () => ({nome_remedio: 'Tratamento teste', dosagem: 'Conforme receita', instrucoes_uso: '', unidade_estoque: 'comprimido', consumo_milesimos: 500, estoque_minimo_milesimos: 1000, estoque_inicial_milesimos: 5000, horarios: ['08:00'], dias: [1,2,3,4,5,6,7], inicio: '2026-01-01', fim: null, fuso: 'America/Sao_Paulo'});
test('validacao estrita separa dosagem de estoque e rejeita dados invalidos', () => {
  assert.equal(treatment(sample()).consumo_milesimos, 500);
  for (const change of [{consumo_milesimos: 0}, {estoque_inicial_milesimos: 0.5}, {fuso: 'invalido'}, {inicio: '2026-02-30'}, {fim: '2025-01-01'}, {dias: [1,1]}, {horarios: ['25:00']}, {admin: true}]) assert.throws(() => treatment({...sample(), ...change}), {code: 'invalid-argument'});
  assert.throws(() => integer(Number.MAX_SAFE_INTEGER), {code: 'invalid-argument'});
});
test('janela UTC respeita semana, periodo e limite de sete dias', () => {
  const med = treatment({...sample(), dias: [1], fim: '2026-11-30'});
  const result = windowOccurrences(med, Date.parse('2026-11-29T12:00:00Z'));
  assert.deepEqual(result.occurrences, [{millis: Date.parse('2026-11-30T11:00:00Z'), local: '2026-11-30 08:00'}]);
});
test('DST: hora inexistente e pulada; hora ambigua usa primeiro instante', () => {
  const med = treatment({...sample(), fuso: 'America/New_York', horarios: ['02:30']});
  const gap = windowOccurrences(med, Date.parse('2026-03-08T05:00:00Z'));
  assert.deepEqual(gap.warnings, ['2026-03-08 02:30']);
  assert.equal(gap.occurrences.length, 6);
  const fold = windowOccurrences({...med, horarios: ['01:30']}, Date.parse('2026-11-01T04:00:00Z'));
  assert.equal(fold.occurrences[0].millis, Date.parse('2026-11-01T05:30:00Z'));
});
module.exports = {sample};
