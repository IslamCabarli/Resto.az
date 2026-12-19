// Only the isolated runner supplies fixtures. No configurable network target.
import http from 'k6/http';
import { Rate, Trend } from 'k6/metrics';

const origin = 'https://load.test:8443/api/v1';
const fixture = JSON.parse(open('/scratch/fixtures.json'));
const failed = new Rate('journey_failed');
const journey = new Trend('journey_ms', true);
const list = new Trend('list_ms', true);
const menu = new Trend('menu_ms', true);
const create = new Trend('create_ms', true);

export const options = {
  scenarios: {
    ordering: { executor: 'per-vu-iterations', vus: 200, iterations: 3, maxDuration: '4m' },
  },
  maxRedirects: 0,
  summaryTrendStats: ['avg', 'med', 'p(95)', 'max'],
  thresholds: {
    http_req_failed: ['rate<0.01'], journey_failed: ['rate<0.01'],
    iterations: ['count==600'], http_reqs: ['count==1800'],
  },
};

function request(method, path, trend, status, payload) {
  const headers = { Accept: 'application/json', 'Accept-Language': ['az', 'en', 'ru'][__VU % 3] };
  if (payload) {
    headers.Authorization = 'Bearer ' + fixture.clients[__VU - 1];
    headers['Content-Type'] = 'application/json';
  }
  const res = http.request(method, origin + path, payload ? JSON.stringify(payload) : null,
    { headers, timeout: '30s', responseCallback: http.expectedStatuses(status) });
  trend.add(res.timings.duration);
  if (res.status !== status) throw new Error('unexpected response');
  return res.json('data');
}

export default function () {
  const start = Date.now();
  let ok = false;
  try {
    const venues = request('GET', '/restaurants', list, 200);
    if (venues.length !== 5) return;
    const index = __VU - 1 + __ITER;
    const venue = venues[index % venues.length];
    const tables = fixture.tables[venue.id];
    const table = tables[index % tables.length];
    const categories = request('GET', '/restaurants/' + venue.id + '/menu', menu, 200);
    const dishes = categories.flatMap(c => c.items).filter(i => i.is_available === true);
    if (categories.length !== 4 || dishes.length !== 24) return;
    const dish = dishes[index % dishes.length];
    const order = request('POST', '/orders', create, 201, {
      table_id: table.id, items: [{ menu_item_id: dish.id, quantity: 2 }],
    });
    const line = order.items[0];
    ok = order.status === 'created' && order.restaurant_id === venue.id && order.table.id === table.id &&
      Number.isSafeInteger(order.id) && order.id > 0 && order.items.length === 1 &&
      line.menu_item_id === dish.id && line.quantity === 2 &&
      line.unit_price_minor === (dish.discounted_price_minor ?? dish.price_minor) &&
      order.subtotal_minor === 2 * dish.price_minor && order.coupon_minor === 0 &&
      order.total_minor === 2 * line.unit_price_minor &&
      order.total_minor === order.subtotal_minor - order.discount_minor;
  } catch (_) {
    // Never include response bodies, URLs or request headers in errors.
  } finally {
    failed.add(!ok);
    journey.add(Date.now() - start);
  }
}

export function handleSummary(data) {
  const metrics = {};
  for (const key of ['iterations', 'vus', 'http_reqs', 'http_req_failed', 'journey_failed',
    'http_req_duration', 'list_ms', 'menu_ms', 'create_ms', 'journey_ms']) {
    metrics[key] = data.metrics[key]?.values ?? null;
  }
  return { stdout: JSON.stringify(metrics) };
}
