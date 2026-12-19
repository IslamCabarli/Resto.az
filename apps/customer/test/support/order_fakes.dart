const testTable = (restaurantId: 1, id: 44, number: 5);
const activeCoupon = {
  'id': 7,
  'status': 'active',
  'amount_minor': 500,
  'expires_at': null,
};
final couponList = {
  'data': [
    activeCoupon,
    {...activeCoupon, 'id': 8, 'status': 'used'},
    {...activeCoupon, 'id': 9, 'expires_at': '2001-01-01T00:00:00Z'},
  ],
};
const demoOrder = <String, dynamic>{
  'id': 101,
  'restaurant_id': 1,
  'status': 'created',
  'table': {'id': 44, 'number': 5},
  'items': [
    {
      'menu_item_id': 31,
      'quantity': 2,
      'unit_price_minor': 800,
      'name': 'Dolma',
      'note': 'Soğansız',
    },
  ],
  'subtotal_minor': 2000,
  'discount_minor': 400,
  'coupon_minor': 500,
  'total_minor': 1100,
  'created_at': '2026-12-19T00:00:00+00:00',
};
final noCouponOrder = <String, dynamic>{
  ...demoOrder,
  'coupon_minor': 0,
  'total_minor': 1600,
};
