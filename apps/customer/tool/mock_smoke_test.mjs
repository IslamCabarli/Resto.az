// Run with: bun tool/mock_smoke_test.mjs
// Start Prism first; see ../README.md. These requests only target a local mock.
import assert from 'node:assert/strict';

// Metadata checks do not pretend that stateless Prism proves review ordering.
const contract = Bun.YAML.parse(await Bun.file(new URL('../../../docs/api/openapi.yaml', import.meta.url)).text());
assert.equal(contract.components.schemas.Restaurant.properties.cover_image_url.nullable, true);
assert.match(contract.paths['/restaurants/{restaurantId}/reviews'].get.description, /newest first/i);
const sandbox = contract.paths['/health'].get.responses['200'].headers['X-Resto-Sandbox'];
assert.equal(sandbox.required, false);
assert.deepEqual(sandbox.schema, {type: 'string', enum: ['local', 'staging']});
assert.match(sandbox.description, /never emitted in production/i);
console.log('PASS contract metadata: optional non-production smoke guard');
const unhealthy = contract.paths['/health'].get.responses['503'];
assert.deepEqual(unhealthy.headers['Retry-After'].schema, {type: 'integer', minimum: 1});
assert.equal(unhealthy.headers['Retry-After'].required, false);
assert.equal(unhealthy.content['application/json'].schema.$ref, '#/components/schemas/Error');
console.log('PASS contract metadata: safe health dependency failure and optional backoff');
for (const path of Object.values(contract.paths)) {
  for (const operation of Object.values(path).filter(item => item.responses)) {
    assert.ok(operation.responses['429']);
  }
}
const rateLimit = contract.components.responses.RateLimited;
assert.equal(rateLimit.headers['Retry-After'].schema.type, 'integer');
assert.equal(rateLimit.content['application/json'].schema.$ref, '#/components/schemas/Error');
console.log('PASS contract metadata: rate limits for all REST operations');
console.log('PASS contract metadata: nullable restaurant cover image');
console.log('PASS contract metadata: newest-first review description');
assert.equal(contract.paths['/tables/resolve'].get.parameters.find(p => p.name === 'token').schema.maxLength, 255);
assert.equal(contract.paths['/tables/resolve'].get.responses['422'].$ref, '#/components/responses/ValidationError');
console.log('PASS contract metadata: bounded QR token');
console.log('PASS contract metadata: QR validation response');

const search = contract.paths['/restaurants'].get;
const schema = name => search.parameters.find(p => p.name === name).schema;
assert.equal(search.responses['422'].$ref, '#/components/responses/ValidationError');
for (const key of ['q', 'cuisine']) assert.equal(schema(key).maxLength, 255);
for (const key of ['min_budget_minor', 'max_budget_minor', 'radius_m']) assert.equal(schema(key).minimum, 0);
for (const [key, bound] of [['lat', 90], ['lng', 180]]) {
  assert.equal(schema(key).minimum, -bound);
  assert.equal(schema(key).maximum, bound);
}
assert.equal(schema('sort').default, 'distance');
assert.equal(schema('page').minimum, 1);
assert.equal(schema('per_page').minimum, 1);
assert.equal(schema('per_page').maximum, 50);
console.log('PASS contract metadata: restaurant search bounds and validation');

const orders = contract.paths['/orders'];
const orderKey = orders.post.parameters.find(p => p.name === 'Idempotency-Key');
assert.equal(orderKey.in, 'header');
assert.equal(orderKey.required, false);
assert.equal(orderKey.schema.format, 'uuid');
assert.ok(orders.post.responses['409']);
const cancelOrder = contract.paths['/orders/{orderId}/cancel'].post;
assert.deepEqual(Object.keys(cancelOrder.responses), ['200', '401', '404', '409', '429']);
assert.equal(cancelOrder.responses['200'].content['application/json'].schema.properties.data.$ref, '#/components/schemas/Order');
console.log('PASS contract metadata: optional order retry UUID and unpaid cancellation');
for (const operation of [orders.post, orders.get, contract.paths['/orders/{orderId}'].get]) {
  assert.equal(operation.responses['429'].content['application/json'].schema.$ref, '#/components/schemas/Error');
}
assert.equal(orders.get.responses['422'].$ref, '#/components/responses/ValidationError');
const orderItem = contract.components.schemas.OrderItem;
assert.equal(orderItem.properties.note.type, 'string');
assert.equal(orderItem.properties.note.nullable, true);
assert.ok(!orderItem.required?.includes('note'));
console.log('PASS contract metadata: optional order item note and order errors');

const broadcast = contract.paths['/broadcasting/auth'];
assert.equal(broadcast.servers[0].url, '/');
assert.deepEqual(broadcast.post.security, [{bearerAuth: []}]);
assert.deepEqual(Object.keys(broadcast.post.responses), ['200', '401', '403', '422', '429', '503']);
assert.deepEqual(broadcast.post.requestBody.content['application/json'].schema.required, ['socket_id', 'channel_name']);
console.log('PASS contract metadata: root kitchen authorization, not a WebSocket subscription');
const staffList = contract.paths['/staff/orders'].get;
const staffUpdate = contract.paths['/staff/orders/{orderId}/status'].patch;
for (const operation of [staffList, staffUpdate]) {
  assert.equal(operation.responses['401'].$ref, '#/components/responses/Unauthorized');
  assert.equal(operation.responses['422'].$ref, '#/components/responses/ValidationError');
  assert.equal(operation.responses['429'].content['application/json'].schema.$ref, '#/components/schemas/Error');
}
assert.equal(staffUpdate.responses['404'].$ref, '#/components/responses/NotFound');
assert.deepEqual(staffUpdate.requestBody.content['application/json'].schema.properties.status.enum,
  ['accepted', 'preparing', 'ready', 'served', 'cancelled']);
console.log('PASS contract metadata: staff order errors and allowed targets');

const pay = contract.paths['/orders/{orderId}/pay'].post;
assert.deepEqual(pay.requestBody.content['application/json'].schema.properties.method.enum, ['apple_pay', 'google_pay']);
assert.ok(pay.parameters.some(p => p.name === 'Idempotency-Key' && p.required && p.schema.format === 'uuid'));
const webhook = contract.paths['/webhooks/payment'].post;
assert.deepEqual(webhook.security, []);
assert.ok(webhook.parameters.some(p => p.name === 'X-Payment-Signature' && p.required));
assert.equal(contract.components.schemas.SandboxPaymentEvent.additionalProperties, false);
const dev = contract.paths['/dev/payments/{session_id}/complete'].post;
assert.equal(dev['x-internal'], true);
for (const operation of [pay, webhook, dev]) {
  assert.equal(operation.responses['404'].$ref, '#/components/responses/NotFound');
  for (const code of [401, 422, 429, 503]) assert.ok(operation.responses[code]);
}
console.log('PASS contract metadata: sandbox payment headers, events, errors and development scope');

const deletion = contract.paths['/me'].delete;
assert.deepEqual(deletion.security, [{ bearerAuth: [] }]);
assert.equal(deletion.requestBody, undefined);
assert.equal(deletion.responses['204'].content, undefined);
assert.equal(deletion.responses['401'].$ref, '#/components/responses/Unauthorized');
for (const code of [403, 409, 429, 503]) {
  assert.equal(deletion.responses[code].content['application/json'].schema.$ref, '#/components/schemas/Error');
}
console.log('PASS contract metadata: authenticated customer deletion, no request or response body');

const push = contract.paths['/me/push-token'];
for (const operation of [push.post, push.delete]) {
  assert.deepEqual(operation.security, [{ bearerAuth: [] }]);
  assert.equal(operation.responses[204].content, undefined);
  for (const code of [401, 403, 429, 503]) assert.ok(operation.responses[code]);
}
assert.equal(push.delete.requestBody, undefined);
assert.ok(push.post.responses[409] && push.post.responses[422]);
const registration = push.post.requestBody.content['application/json'].schema;
assert.equal(registration.additionalProperties, false);
assert.deepEqual(registration.required, ['platform', 'device_token']);
assert.deepEqual(registration.properties.platform.enum, ['android', 'ios']);
assert.equal(registration.properties.device_token.writeOnly, true);
assert.equal(registration.properties.device_token.minLength, 16);
assert.equal(registration.properties.device_token.maxLength, 4096);
console.log('PASS contract metadata: session-scoped push opt-in and removal');

const staffMenu = contract.paths['/staff/menu'];
const staffCreate = contract.paths['/staff/menu/items'].post;
const itemPath = contract.paths['/staff/menu/items/{itemId}'];
for (const op of [staffMenu.get, staffCreate, itemPath.patch, itemPath.delete]) {
  assert.deepEqual(op.security ?? contract.security, [{bearerAuth: []}]);
  for (const status of [401, 403, 404, 422, 429]) assert.ok(op.responses[status]);
}
for (const op of [itemPath.patch, itemPath.delete]) {
  assert.ok(op.parameters.some(p => p.$ref === '#/components/parameters/MenuIfMatch'));
  assert.ok(op.responses[412]);
}
assert.ok(itemPath.patch.responses[409]);
assert.equal(itemPath.delete.responses[204].content, undefined);
const {StaffMenu, StaffMenuPatch, StaffMenuCreate, StaffMenuItem} = contract.components.schemas;
assert.deepEqual(StaffMenu.properties.role.enum, ['owner', 'manager', 'kitchen']);
assert.equal(StaffMenuPatch.additionalProperties, false);
assert.equal(StaffMenuCreate.additionalProperties, false);
assert.equal(StaffMenuPatch.minProperties, 1);
assert.ok(StaffMenuItem.required.includes('is_archived'));
assert.equal(StaffMenuPatch.properties.discount_percent.nullable, true);
console.log('PASS contract metadata: staff menu membership, archive, writes and version preconditions');

function checkRestaurantCover(restaurant) {
  assert.ok(Object.hasOwn(restaurant, 'cover_image_url'));
  assert.ok(restaurant.cover_image_url === null || typeof restaurant.cover_image_url === 'string');
}

const base = process.env.MOCK_BASE_URL ?? 'http://127.0.0.1:4010/api/v1';
assert.equal(new URL(base).hostname, '127.0.0.1', 'Only a local mock is allowed');

const cases = [
  ['GET', '/health', 200],
  ['POST', '/auth/logout', 204],
  ['POST', '/auth/otp/request', 204, { phone: '+994501234567' }],
  ['POST', '/auth/otp/verify', 200, { phone: '+994501234567', code: '123456' }],
  ['GET', '/me', 200],
  ['DELETE', '/me', 204],
  ['POST', '/me/push-token', 204, { platform: 'android', device_token: 'mock-device-only-1' }],
  ['POST', '/me/push-token', 422, { platform: 'ios', device_token: 'short' }],
  ['DELETE', '/me/push-token', 204],
  ['PATCH', '/me', 200, { name: 'Murad', locale: 'az' }],
  ['GET', '/restaurants?min_budget_minor=2000&max_budget_minor=5000', 200],
  ['GET', '/restaurants?q=nar&cuisine=demo&has_discount=true&lat=40.4&lng=49.8&radius_m=3000&sort=distance&page=2&per_page=50', 200],
  ['GET', '/restaurants/1', 200],
  ['GET', '/restaurants/1/menu', 200],
  ['GET', '/restaurants/1/reviews', 200],
  ['POST', '/restaurants/1/reviews', 201, { order_id: 101, rating: 5 }],
  ['GET', '/tables/resolve?token=k9Xp2mQ7', 200],
  ['GET', '/tables/resolve', 422],
  ['GET', `/tables/resolve?token=${'x'.repeat(256)}`, 422],
  ['POST', '/orders', 201, { table_id: 12, items: [{ menu_item_id: 31, quantity: 2 }] }],
  ['POST', '/orders', 201, { table_id: 12, items: [{ menu_item_id: 31, quantity: 1, note: 'Soğansız' }] }],
  ['POST', '/orders', 422, { table_id: 12, items: [{ menu_item_id: 31, quantity: 0 }] }],
  ['GET', '/orders', 200],
  ['GET', '/orders/101', 200],
  ['POST', '/orders/101/cancel', 200],
  ['POST', '/orders/101/pay', 200, { method: 'google_pay' }],
  ['POST', '/orders/101/pay', 200, { method: 'apple_pay' }],
  ['POST', '/orders/101/pay', 422, { method: 'cash' }],
  ['POST', '/webhooks/payment', 202, {
    session_id: '80be8600-f9ce-4394-97da-635c33363c40', status: 'succeeded', amount_minor: 3000, currency: 'AZN',
  }],
  ['POST', '/webhooks/payment', 422, {}],
  ['POST', '/dev/payments/80be8600-f9ce-4394-97da-635c33363c40/complete', 202],
  ['GET', '/me/coupons', 200],
  ['GET', '/me/loyalty', 200],
  ['POST', '/broadcasting/auth', 200, {socket_id: '123.456', channel_name: 'private-restaurant.1.orders'}],
  ['POST', '/broadcasting/auth', 422, {socket_id: 'bad', channel_name: 'public'}],
  ['GET', '/staff/menu', 200],
  ['POST', '/staff/menu/items', 201, {category_id: 3, name: {az: 'Plov'}, price_minor: 1800, is_available: true}],
  ['POST', '/staff/menu/items', 422, {category_id: 3, name: {en: 'Pilaf'}, price_minor: 1800, is_available: true}],
  ['PATCH', '/staff/menu/items/31', 200, {is_available: false}],
  ['PATCH', '/staff/menu/items/31', 200, {price_minor: 1800, discount_percent: 15}],
  ['PATCH', '/staff/menu/items/31', 200, {discount_percent: null}],
  ['PATCH', '/staff/menu/items/31', 422, {name: {az: '  '}}],
  ['PATCH', '/staff/menu/items/31', 422, {price_minor: 0}],
  ['PATCH', '/staff/menu/items/31', 422, {price_minor: 1.5}],
  ['PATCH', '/staff/menu/items/31', 422, {discount_percent: 91}],
  ['PATCH', '/staff/menu/items/31', 422, {is_archived: true}],
  ['PATCH', '/staff/menu/items/31', 422, {}],
  ['DELETE', '/staff/menu/items/31', 204],
  ['GET', '/staff/orders', 200],
  ['GET', '/staff/orders?status=paid', 200],
  ['GET', '/staff/orders?status=unknown', 422],
  ['PATCH', '/staff/orders/101/status', 422, { status: 'unknown' }],
  ['PATCH', '/staff/orders/101/status', 200, { status: 'accepted' }],
  ['POST', '/auth/otp/request', 422, {}],
];

function checkMoney(value) {
  if (!value || typeof value !== 'object') return;
  for (const [key, item] of Object.entries(value)) {
    if (key.endsWith('_minor') && item !== null) {
      assert.ok(Number.isSafeInteger(item), `${key} must be integer qepik`);
    }
    checkMoney(item);
  }
}

for (const [method, path, status, body] of cases) {
  const headers = {
    'Accept-Language': 'az',
    'Content-Type': 'application/json',
    'Idempotency-Key': 'b6781872-a164-4ef3-b64b-cda5a9727575',
  };
  // Health is public: do not accidentally rely on the mock bearer header.
  // Shape only: Prism cannot check HMAC or simulate an actual paid transition.
  if (path === '/webhooks/payment') headers['X-Payment-Signature'] = '0'.repeat(64);
  else if (path !== '/health') headers.Authorization = 'Bearer mock-token';
  if (path === '/orders' && body?.items[0].quantity === 2) delete headers['Idempotency-Key'];
  if (path.startsWith('/staff/menu/items/')) headers['If-Match'] = '"1"';
  const url = path === '/broadcasting/auth' ? new URL(path, base) : base + path;
  const response = await fetch(url, {
    method,
    headers,
    body: body === undefined ? undefined : JSON.stringify(body),
    signal: AbortSignal.timeout(10000),
  });
  const text = await response.text();
  assert.equal(response.status, status, `${method} ${path}: ${text}`);
  if (status === 204) assert.equal(text, '', `${path}: 204 must have no body`);
  if (text) {
    const json = JSON.parse(text);
    checkMoney(json);
    if (status === 422) {
      assert.equal(typeof json.code, 'string');
      assert.equal(typeof json.message, 'string');
      assert.ok(json.errors !== null && typeof json.errors === 'object' && !Array.isArray(json.errors));
    } else if (status === 202) {
      assert.equal(json.data.accepted, true);
    } else if (path === '/broadcasting/auth') {
      assert.deepEqual(Object.keys(json), ['auth']);
      assert.equal(typeof json.auth, 'string');
    } else if (path === '/health') {
      assert.deepEqual(json, { status: 'ok' });
    } else if (path === '/auth/otp/verify') {
      assert.equal(typeof json.token, 'string');
      assert.ok(json.user);
    } else {
      assert.ok(Object.hasOwn(json, 'data'), `${path}: missing data envelope`);
      if (path.startsWith('/restaurants?')) json.data.forEach(checkRestaurantCover);
      if (path.endsWith('/cancel')) assert.equal(json.data.status, 'cancelled');
      if (path.startsWith('/staff/menu')) {
        const item = path === '/staff/menu' ? json.data.categories[0].items[0] : json.data;
        assert.equal(item.name.az, 'Plov');
        assert.equal(item.price_minor, 1800);
        assert.equal(item.discounted_price_minor, method === 'POST' ? null : 1530);
        assert.equal(item.is_archived, false);
      }
      if (path === '/restaurants/1') checkRestaurantCover(json.data);
      if (path.startsWith('/tables/resolve?')) checkRestaurantCover(json.data.restaurant);
    }
  }
  console.log(`PASS ${method} ${path} -> ${status}`);
}
console.log(`Passed ${cases.length} HTTP mock checks and 16 contract metadata checks. Prism is stateless, not a backend.`);
