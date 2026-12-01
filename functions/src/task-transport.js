'use strict';
// Produção usa Admin SDK/IAM. Local usa a API HTTP do emulador Tasks instalado,
// evitando a descoberta de service account do Admin 13.7 em Windows.
function createTaskTransport({getQueue,projectId,env = process.env,request = fetch}) {
  return async (data, options) => {
    if (env.FUNCTIONS_EMULATOR !== 'true') {
      if (env.CLOUD_TASKS_EMULATOR_HOST) throw new Error('Inconsistent task environment');
      return getQueue().enqueue(data,options);
    }
    if (!env.CLOUD_TASKS_EMULATOR_HOST || !env.FIRESTORE_EMULATOR_HOST || !projectId.startsWith('demo-')) throw new Error('Local task environment incomplete');
    const host = new URL(`http://${env.CLOUD_TASKS_EMULATOR_HOST}`);
    if (!['127.0.0.1','localhost','[::1]'].includes(host.hostname) || host.username || host.password) throw new Error('Task emulator must be loopback');
    const path = `projects/${encodeURIComponent(projectId)}/locations/us-central1/queues/checkDoseDeadline/tasks`;
    const response = await request(new URL(path,host), {method:'POST',headers:{'Content-Type':'application/json'},signal:AbortSignal.timeout(15000),body:JSON.stringify({task:{name:`${path}/${options.id}`,scheduleTime:options.scheduleTime.toISOString(),httpRequest:{url:'',headers:{'Content-Type':'application/json'},body:Buffer.from(JSON.stringify({data})).toString('base64')}}})});
    if (response.status === 409) { const error = new Error('Task already exists'); error.code='functions/task-already-exists'; throw error; }
    if (!response.ok) throw new Error('Local task transport failed');
  };
}
module.exports = {createTaskTransport};
