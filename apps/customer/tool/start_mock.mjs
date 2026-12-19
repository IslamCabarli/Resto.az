// Run from apps/customer: bun tool/start_mock.mjs
// Uses the owner's unchanged contract. Only loopback ports are exposed.
import { resolve } from 'node:path';
const contract = resolve(import.meta.dir, '../../../docs/api/openapi.yaml');
if (!await Bun.file(contract).exists()) throw Error('Fetch the OpenAPI contract from develop first.');
const prism = Bun.spawn([process.execPath, 'x', '@stoplight/prism-cli@5.14.2',
  'mock', contract, '--host', '127.0.0.1', '--port', '4011'],
  { stdout: 'inherit', stderr: 'inherit' });
const server = Bun.serve({hostname: '127.0.0.1', port: 4010,
  async fetch(request) {
    const url = new URL(request.url);
    const broadcast = url.pathname === '/broadcasting/auth';
    if (!broadcast && !url.pathname.startsWith('/api/v1/')) return new Response(null, {status: 404});
    if (url.pathname === '/api/v1/broadcasting/auth') return new Response(null, {status: 404});
    url.hostname = '127.0.0.1'; url.port = '4011';
    if (!broadcast) url.pathname = url.pathname.slice('/api/v1'.length);
    try { return await fetch(new Request(url, request)); }
    catch { return Response.json({code: 'mock_unavailable', message: 'Prism is starting'}, {status: 503}); }
  },
});
function stop() { server.stop(true); prism.kill(); }
process.on('SIGINT', () => {stop(); process.exit(0);});
process.on('SIGTERM', () => {stop(); process.exit(0);});
console.log('Mock: http://127.0.0.1:4010/api/v1 (Android: http://10.0.2.2:4010/api/v1)');
const code = await prism.exited;
server.stop(true);
process.exit(code);
