import assert from 'node:assert/strict';
import test from 'node:test';
import {smoke} from './smoke.mjs';

const origin = 'https://drill.test';
const staging = {
  BASE_URL: origin + '/api/v1', SMOKE_ENV: 'staging', SMOKE_APPROVED_ORIGIN: origin,
  SMOKE_CUSTOMER_PHONE: '+9941' + '0'.repeat(8), SMOKE_TABLE_TOKEN: 'synthetic-qr',
  SMOKE_STAFF_TOKEN: 'fixture-staff', REVERB_APP_KEY: 'fixture-key',
};
const customer = 'fixture-customer';
const session = '00000000-0000-4000-8000-000000000001';
const otp = '765432';

async function run(env = staging, {signal = 'staging', fail, ack = true, provider = 'fake',
  committed = 'paid', code = otp, redirect, event = 'OrderCreated', subscription = true} = {}) {
  const calls = [];
  const lines = [];
  let socket;
  let closed = false;
  const emit = (event, data, channel) => socket.onmessage({data: JSON.stringify({event, data, channel})});
  const kitchen = 'private-restaurant.42.orders';
  const order = {id: 99, restaurant_id: 42, table: {id: 2}, items: [{menu_item_id: 4}],
    subtotal_minor: 1234, discount_minor: 100, coupon_minor: 0, total_minor: 1134};
  const passed = await smoke(env, {
    log: line => lines.push(line), code: async () => code,
    connect(url, source) {
      assert.equal(source, new URL(env.BASE_URL).origin);
      assert.equal(new URL(url).pathname, '/app/fixture-key');
      socket = {
        send(msg) {
          const body = JSON.parse(msg);
          assert.equal(body.event, 'pusher:subscribe');
          assert.equal(body.data.channel, kitchen);
          assert.equal(body.data.auth, 'private-auth');
          emit(subscription ? 'pusher_internal:subscription_succeeded' : 'pusher:error', {}, kitchen);
        },
        close() { closed = true; },
      };
      queueMicrotask(() => emit('pusher:connection_established', JSON.stringify({socket_id: '1.2'})));
      return socket;
    },
    async request(url, options) {
      const path = new URL(url).pathname;
      const route = path.replace(/^\/api\/v1/, '');
      calls.push({route, options});
      assert.equal(new URL(url).origin, new URL(env.BASE_URL).origin);
      assert.equal(options.redirect, 'error');
      if (fail === route) throw new Error('sensitive ' + url + customer + session + otp);
      let status = 200;
      let body;
      switch (route) {
        case '/health': body = {status: 'ok'}; break;
        case '/restaurants': body = {data: [{id: 42}]}; break;
        case '/restaurants/42/menu':
          body = {data: [{items: [{id: 4, is_available: true, price_minor: 1234}]}]}; break;
        case '/tables/resolve':
          assert.equal(new URL(url).searchParams.get('token'), env.SMOKE_TABLE_TOKEN);
          body = {data: {restaurant: {id: 42}, table: {id: 2, number: 1}}}; break;
        case '/me': body = {data: {role: 'staff', restaurant_id: 42}}; break;
        case '/auth/otp/request': case '/auth/logout': status = 204; break;
        case '/auth/otp/verify':
          body = {token: customer, user: {role: 'guest', phone: env.SMOKE_CUSTOMER_PHONE}}; break;
        case '/broadcasting/auth':
          assert.equal(path, '/broadcasting/auth');
          assert.equal(options.headers.Authorization, 'Bearer ' + env.SMOKE_STAFF_TOKEN);
          body = {auth: 'private-auth'}; break;
        case '/orders':
          assert.equal(options.headers.Authorization, 'Bearer ' + customer);
          assert.deepEqual(JSON.parse(options.body), {table_id: 2, items: [{menu_item_id: 4, quantity: 1}]});
          body = {data: {...order, status: 'created'}}; status = 201; break;
        case '/orders/99/pay':
          assert.match(options.headers['Idempotency-Key'], /^[a-f0-9-]{36}$/);
          body = {data: {amount_minor: 1134, client_payload: {provider, session_id: session}}}; break;
        case '/dev/payments/' + session + '/complete':
          status = 202; body = {data: {accepted: ack}};
          emit(event, JSON.stringify({...order, status: 'paid'}), kitchen); break;
        case '/orders/99': body = {data: {...order, status: committed}}; break;
        default: throw new Error('unexpected endpoint');
      }
      return {status, redirected: route === redirect, json: async () => body,
        headers: new Headers(signal ? {'X-Resto-Sandbox': signal} : {})};
    },
  });
  for (const secret of [customer, session, otp, 'private-auth', env.SMOKE_TABLE_TOKEN, env.SMOKE_CUSTOMER_PHONE,
    env.SMOKE_STAFF_TOKEN, env.BASE_URL, 'sensitive'].filter(Boolean)) {
    assert.equal(lines.join(' ').includes(secret), false);
  }
  return {passed, calls, closed, lines};
}

test('production defaults to three public GETs even with sandbox settings and marker', async () => {
  const {passed, calls, closed} = await run({...staging, SMOKE_ENV: undefined});
  assert.equal(passed, true);
  assert.equal(closed, false);
  assert.deepEqual(calls.map(c => c.route), ['/health', '/restaurants', '/restaurants/42/menu']);
  for (const {options} of calls) {
    assert.equal(options.method, 'GET');
    assert.equal(options.headers.Authorization, undefined);
    assert.equal(options.body, undefined);
  }
});

for (const [label, change] of Object.entries({
  typo: {SMOKE_ENV: 'prod'}, 'no pin': {SMOKE_APPROVED_ORIGIN: undefined},
  mismatch: {SMOKE_APPROVED_ORIGIN: 'https://other.test'}, 'unsafe TLS': {NODE_TLS_REJECT_UNAUTHORIZED: '0'},
  'remote local': {SMOKE_ENV: 'local'}, 'remote WS port': {SMOKE_LOCAL_WS_PORT: '8080'},
  userinfo: {BASE_URL: 'https://user@drill.test'}, query: {BASE_URL: origin + '?q=x'},
  plaintext: {BASE_URL: 'http://drill.test', SMOKE_APPROVED_ORIGIN: 'http://drill.test'},
  'QR injection': {SMOKE_TABLE_TOKEN: 'fake&extra=1'},
})) {
  test(label + ' fails before network access', async () => {
    const result = await run({...staging, ...change});
    assert.equal(result.passed, false);
    assert.equal(result.calls.length, 0);
  });
}

for (const signal of ['', 'local', 'production', 'staging, local']) {
  test('wrong or absent server mode: ' + signal, async () => {
    const {passed, calls} = await run(staging, {signal});
    assert.equal(passed, false);
    assert.deepEqual(calls.map(c => c.route), ['/health']);
  });
}

test('staging: OTP, subscription, single order/payment, committed status, matching event and logout', async () => {
  const {passed, closed, calls} = await run();
  assert.ok(passed && closed);
  assert.equal(calls.filter(c => c.route === '/orders').length, 1);
  assert.equal(calls.at(-1).route, '/auth/logout');
});

test('local loopback only; separate Reverb port', async () => {
  const base = 'http://127.0.0.1:8000';
  const result = await run({...staging, BASE_URL: base, SMOKE_ENV: 'local', SMOKE_APPROVED_ORIGIN: base,
    SMOKE_LOCAL_WS_PORT: '8080'}, {signal: 'local'});
  assert.ok(result.passed && result.closed);
});

test('staging never sends local shortcut', async () => {
  const {passed, calls} = await run(staging, {code: '123456'});
  assert.equal(passed, false);
  assert.equal(calls.at(-1).route, '/auth/otp/request');
});

for (const [label, settings] of Object.entries({
  'no subscription': {subscription: false}, 'ambiguous create': {fail: '/orders'},
  redirect: {redirect: '/orders/99/pay'}, 'not fake': {provider: 'other'},
  'bad acknowledgment': {ack: false}, 'not committed': {committed: 'cancelled'},
  'WS error': {event: 'pusher:error'}, 'logout failed': {fail: '/auth/logout'},
})) {
  test(label + ' fails closed; no order retry, close and attempt logout', async () => {
    const {passed, calls, closed} = await run(staging, settings);
    assert.equal(passed, false);
    assert.ok(closed);
    assert.equal(calls.at(-1).route, '/auth/logout');
    assert.equal(calls.filter(c => c.route === '/orders').length, settings.subscription === false ? 0 : 1);
    if (settings.provider || settings.redirect) assert.ok(!calls.some(c => c.route.startsWith('/dev/')));
  });
}
