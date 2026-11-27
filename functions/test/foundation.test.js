'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {serviceStatus} = require('../src/service-status');
for (const method of ['GET', 'POST', 'DELETE']) {
  test(`service status ${method}`, () => {
    let code, body;
    const response = {
      set(key, value) { assert.equal(key, 'Cache-Control'); assert.equal(value, 'no-store'); },
      status(value) { code = value; return this; },
      send(value) { body = value; }, json(value) { body = value; },
    };
    serviceStatus({method}, response);
    assert.equal(code, method === 'GET' ? 200 : 405);
    if (method === 'GET') assert.deepEqual(body, {service: 'cuidarbem', status: 'ready'});
  });
}
