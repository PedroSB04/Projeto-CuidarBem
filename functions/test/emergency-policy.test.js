'use strict';
const {test}=require('node:test');
const assert=require('node:assert/strict');
const {phone}=require('../src/emergency');
test('SOS: telefone canonico sem USSD, URI arbitraria, ramal ou caracteres Unicode',()=>{
  assert.equal(phone('+1 (202) 555-0123'),'+12025550123');
  assert.equal(phone('(31) 99999-9999'),'31999999999');
  for(const value of ['','123','tel:+12025550123','*12345678#','12345678;1','12345678,1','１２３４５６７８','++12025550123','1234567890123456',{},null]) assert.throws(()=>phone(value));
});
