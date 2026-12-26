// Node 24.2+; no dependencies. Never print responses, inputs, URLs or exceptions.
import {randomUUID} from 'node:crypto';
import {setTimeout as delay} from 'node:timers/promises';
import {once} from 'node:events';

function check(value) {
  if (!value) throw new Error('check failed');
}
const positive = n => Number.isSafeInteger(n) && n > 0;
const money = n => Number.isSafeInteger(n) && n >= 0;
const decode = data => typeof data === 'string' ? JSON.parse(data) : data;

function settings(env) {
  const mode = env.SMOKE_ENV ?? 'production';
  check(['local', 'staging', 'production'].includes(mode));
  const base = new URL(env.BASE_URL);
  const api = base.origin + '/api/v1';
  check([base.origin, base.origin + '/', api, api + '/'].includes(env.BASE_URL));
  check(env.NODE_TLS_REJECT_UNAUTHORIZED !== '0' && process.env.NODE_TLS_REJECT_UNAUTHORIZED !== '0');
  const local = mode === 'local';
  if (local) check(['127.0.0.1', 'localhost', '[::1]'].includes(base.hostname));
  check(base.protocol === 'https:' || (local && base.protocol === 'http:'));
  if (mode === 'production') return {api, mode};

  // Independent operator pin, never inferred from a server response or redirect.
  check(env.SMOKE_APPROVED_ORIGIN === base.origin);
  check(/^[A-Za-z0-9._~-]{8,255}$/.test(env.SMOKE_TABLE_TOKEN ?? ''));
  check(/^\+994[1-9][0-9]{8}$/.test(env.SMOKE_CUSTOMER_PHONE ?? ''));
  check(/^[!-~]{10,512}$/.test(env.SMOKE_STAFF_TOKEN ?? ''));
  check(/^[\w-]{1,80}$/.test(env.REVERB_APP_KEY ?? ''));
  const url = new URL(base.origin);
  url.protocol = base.protocol === 'https:' ? 'wss:' : 'ws:';
  if (env.SMOKE_LOCAL_WS_PORT) {
    check(local && /^[1-9]\d{0,4}$/.test(env.SMOKE_LOCAL_WS_PORT) && Number(env.SMOKE_LOCAL_WS_PORT) <= 65535);
    url.port = env.SMOKE_LOCAL_WS_PORT;
  }
  url.pathname = '/app/' + env.REVERB_APP_KEY;
  url.search = 'protocol=7&client=resto&version=1.0';
  return {mode, api, socket: url.href, staff: env.SMOKE_STAFF_TOKEN,
    phone: env.SMOKE_CUSTOMER_PHONE, qr: env.SMOKE_TABLE_TOKEN};
}

async function stagingCode() {
  // Only an operator-controlled pipe; never echo a code on an interactive terminal.
  check(!process.stdin.isTTY);
  try {
    const [chunk] = await once(process.stdin, 'data', {signal: AbortSignal.timeout(90000)});
    const value = chunk.toString('utf8').trim();
    check(/^\d{6}$/.test(value));
    return value;
  } finally {
    process.stdin.destroy();
  }
}

function kitchen(socket, venue) {
  const channel = 'private-restaurant.' + venue + '.orders';
  let failed = false;
  let subscribed = false;
  let socketId;
  let joining = false;
  let orderId;
  let received = false;
  socket.onerror = socket.onclose = () => { failed = true; };
  socket.onmessage = ({data}) => {
    try {
      const frame = JSON.parse(data);
      if (frame.event === 'pusher:ping') {
        socket.send(JSON.stringify({event: 'pusher:pong', data: {}}));
      } else if (frame.event === 'pusher:connection_established') {
        check(!socketId);
        socketId = decode(frame.data).socket_id;
        check(/^\d+\.\d+$/.test(socketId));
      } else if (frame.event === 'pusher_internal:subscription_succeeded') {
        check(joining && frame.channel === channel);
        subscribed = true;
      } else if (frame.event === 'OrderCreated' && frame.channel === channel && orderId) {
        const ticket = decode(frame.data);
        if (ticket.id === orderId && ticket.restaurant_id === venue && ticket.status === 'paid') received = true;
      } else if (frame.event === 'pusher:error' || frame.event === 'pusher:subscription_error') {
        failed = true;
      }
    } catch { failed = true; }
  };
  async function waitFor(condition) {
    for (let i = 0; i < 150; i++) {
      check(!failed);
      if (condition()) return;
      await delay(80);
    }
    check(false);
  }
  return {
    async join(authorize) {
      await waitFor(() => socketId);
      const {auth} = await authorize({socket_id: socketId, channel_name: channel});
      check(typeof auth === 'string' && auth.length > 0 && !failed);
      joining = true;
      socket.send(JSON.stringify({event: 'pusher:subscribe', data: {channel, auth}}));
      await waitFor(() => subscribed);
    },
    expect(id) { check(!failed); orderId = id; },
    delivered() { return waitFor(() => received); },
  };
}

export async function smoke(env, {request = fetch, connect = (url, origin) => new WebSocket(url, {headers: {Origin: origin}}),
  code = stagingCode, log = console.log} = {}) {
  let step = 'configuration';
  let token;
  let socket;
  let passed = false;
  let writable = false;
  let http;
  const start = name => { step = name; log('CHECK ' + name); };
  try {
    const {api, mode, staff, phone, qr, socket: ws} = settings(env);
    http = async (path, {status = 200, body, bearer, key} = {}) => {
      const headers = {Accept: 'application/json'};
      if (body || bearer) check(writable);
      if (body) headers['Content-Type'] = 'application/json';
      if (bearer) headers.Authorization = 'Bearer ' + bearer;
      if (key) headers['Idempotency-Key'] = key;
      const root = path === '/broadcasting/auth' ? new URL(api).origin : api;
      const response = await request(root + path, {method: body ? 'POST' : 'GET', headers,
        body: body ? JSON.stringify(body) : undefined, cache: 'no-store', redirect: 'error',
        signal: AbortSignal.timeout(8000)});
      check(response.status === status && !response.redirected);
      if (status === 204) return;
      const json = await response.json();
      if (path === '/health') {
        check(json.status === 'ok');
        if (mode !== 'production') {
          check(response.headers.get('X-Resto-Sandbox') === mode);
          writable = true;
        }
      }
      return json;
    };
    start('health');
    await http('/health');
    start('restaurants');
    const list = (await http('/restaurants')).data;
    check(Array.isArray(list) && list.length && positive(list[0].id));
    let venue = list[0].id;
    let table;
    if (writable) {
      start('resolve table');
      const resolved = (await http('/tables/resolve?token=' + encodeURIComponent(qr))).data;
      venue = resolved.restaurant.id;
      table = resolved.table.id;
      check(positive(venue) && positive(table) && positive(resolved.table.number));
    }
    start('menu');
    const categories = (await http('/restaurants/' + venue + '/menu')).data;
    check(Array.isArray(categories) && categories.every(c => Array.isArray(c.items)));
    const item = categories.flatMap(c => c.items).find(i => i.is_available === true && positive(i.id)
      && positive(i.price_minor) && positive(i.discounted_price_minor ?? i.price_minor));
    check(item);
    if (!writable) {
      log('PASS production read-only');
      return true;
    }
    start('staff scope');
    const user = (await http('/me', {bearer: staff})).data;
    check(user.role === 'staff' && user.restaurant_id === venue);
    start('OTP request');
    await http('/auth/otp/request', {status: 204, body: {phone}});
    start('OTP verify');
    const otp = mode === 'local' ? '123456' : await code();
    check(/^\d{6}$/.test(otp) && (mode === 'local' || otp !== '123456'));
    const login = await http('/auth/otp/verify', {body: {phone, code: otp}});
    check(typeof login.token === 'string' && login.token.length > 0);
    token = login.token;
    check(login.user.role === 'guest' && login.user.phone === phone);
    start('kitchen subscription');
    socket = connect(ws, new URL(api).origin);
    const feed = kitchen(socket, venue);
    await feed.join(body => {
      start('kitchen authorization');
      return http('/broadcasting/auth', {body, bearer: staff});
    });
    start('create order');
    const order = (await http('/orders', {status: 201, bearer: token,
      body: {table_id: table, items: [{menu_item_id: item.id, quantity: 1}]}})).data;
    check(positive(order.id) && order.status === 'created' && order.restaurant_id === venue
      && order.table.id === table && order.items.length === 1 && order.items[0].menu_item_id === item.id);
    check([order.subtotal_minor, order.discount_minor, order.coupon_minor].every(money)
      && positive(order.total_minor) && order.coupon_minor === 0
      && order.subtotal_minor - order.discount_minor === order.total_minor);
    feed.expect(order.id);
    const path = '/orders/' + order.id;
    start('sandbox payment');
    const payment = (await http(path + '/pay', {bearer: token, key: randomUUID(),
      body: {method: 'google_pay'}})).data;
    const client = payment.client_payload;
    check(payment.amount_minor === order.total_minor && client.provider === 'fake'
      && /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(client.session_id));
    const ack = await http('/dev/payments/' + client.session_id + '/complete', {status: 202, bearer: token, body: {}});
    check(ack.data.accepted === true);
    start('committed status');
    for (let i = 0; i < 20; i++) {
      const current = (await http(path, {bearer: token})).data;
      check(current.id === order.id && current.total_minor === order.total_minor && current.restaurant_id === venue);
      if (current.status === 'paid') { passed = true; break; }
      check(current.status === 'created');
      await delay(800);
    }
    check(passed);
    start('kitchen delivery');
    await feed.delivered();
  } catch {
    passed = false;
    log('FAIL ' + step);
  } finally {
    try { socket?.close(); } catch { passed = false; log('FAIL close'); }
    if (token) {
      try { await http('/auth/logout', {bearer: token, status: 204, body: {}}); }
      catch { passed = false; log('FAIL logout'); }
    }
  }
  if (passed) log('PASS sandbox journey');
  return passed;
}

if (import.meta.main) {
  const deadline = setTimeout(() => { console.error('FAIL deadline'); process.exit(1); }, 240000);
  try { process.exitCode = await smoke(process.env) ? 0 : 1; }
  finally { clearTimeout(deadline); }
}
