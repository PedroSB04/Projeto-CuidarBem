'use strict';
function serviceStatus(request, response) {
  response.set('Cache-Control', 'no-store');
  if (request.method !== 'GET') return response.status(405).send('Method not allowed');
  return response.status(200).json({service: 'cuidarbem', status: 'ready'});
}
module.exports = {serviceStatus};
