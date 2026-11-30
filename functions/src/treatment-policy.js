'use strict';
const {DateTime, IANAZone} = require('luxon');
const {HttpsError} = require('firebase-functions/v2/https');
const {fields} = require('./identity');
function integer(value, minimum = 0, maximum = 1000000000) {
  if (!Number.isSafeInteger(value) || value < minimum || value > maximum) throw new HttpsError('invalid-argument', 'Quantidade invalida.');
  return value;
}
function text(value, max, optional = false) {
  if (typeof value !== 'string' || (!optional && !value.trim()) || value.length > max) throw new HttpsError('invalid-argument', 'Texto invalido.');
  return value.trim();
}
function treatment(data) {
  fields(data, ['nome_remedio', 'dosagem', 'instrucoes_uso', 'unidade_estoque', 'consumo_milesimos', 'estoque_minimo_milesimos', 'estoque_inicial_milesimos', 'horarios', 'dias', 'inicio', 'fim', 'fuso']);
  const result = {
    nome_remedio: text(data.nome_remedio, 100), dosagem: text(data.dosagem, 120),
    instrucoes_uso: text(data.instrucoes_uso, 500, true), unidade_estoque: text(data.unidade_estoque, 32),
    consumo_milesimos: integer(data.consumo_milesimos, 1), estoque_minimo_milesimos: integer(data.estoque_minimo_milesimos),
    estoque_inicial_milesimos: integer(data.estoque_inicial_milesimos), fuso: text(data.fuso, 100),
  };
  if (!IANAZone.isValidZone(result.fuso)) throw new HttpsError('invalid-argument', 'Informe um fuso IANA valido.');
  for (const key of ['inicio', 'fim']) {
    const value = data[key];
    if (key === 'fim' && value === null) { result[key] = null; continue; }
    if (typeof value !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(value) || !DateTime.fromISO(value, {zone: result.fuso}).isValid) throw new HttpsError('invalid-argument', 'Data invalida.');
    result[key] = value;
  }
  if (result.fim && result.fim < result.inicio) throw new HttpsError('invalid-argument', 'Fim anterior ao inicio.');
  if (!Array.isArray(data.horarios) || data.horarios.length < 1 || data.horarios.length > 6 || data.horarios.some((h) => typeof h !== 'string' || !/^([01]\d|2[0-3]):[0-5]\d$/.test(h)) || new Set(data.horarios).size !== data.horarios.length) throw new HttpsError('invalid-argument', 'Informe de um a seis horarios distintos.');
  if (!Array.isArray(data.dias) || !data.dias.length || data.dias.length > 7 || data.dias.some((d) => !Number.isInteger(d) || d < 1 || d > 7) || new Set(data.dias).size !== data.dias.length) throw new HttpsError('invalid-argument', 'Dias invalidos: segunda=1, domingo=7.');
  return {...result, horarios: [...data.horarios].sort(), dias: [...data.dias].sort()};
}
function windowOccurrences(med, now) {
  const start = DateTime.fromMillis(now, {zone: med.fuso}).startOf('day');
  const occurrences = [];
  const warnings = [];
  for (let offset = 0; offset < 7; offset++) {
    const day = start.plus({days: offset});
    const date = day.toISODate();
    if (date < med.inicio || (med.fim && date > med.fim) || !med.dias.includes(day.weekday)) continue;
    for (const time of med.horarios) {
      let instant = DateTime.fromISO(`${date}T${time}`, {zone: med.fuso});
      if (!instant.isValid || instant.toFormat('HH:mm') !== time) { warnings.push(`${date} ${time}`); continue; }
      instant = instant.getPossibleOffsets().sort((a,b) => a.toMillis() - b.toMillis())[0];
      if (instant.toMillis() >= now) occurrences.push({millis: instant.toMillis(), local: `${date} ${time}`});
    }
  }
  return {occurrences, warnings};
}
module.exports = {integer, text, treatment, windowOccurrences};
