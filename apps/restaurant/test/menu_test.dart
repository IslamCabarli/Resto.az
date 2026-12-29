import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:restaurant/features/menu/domain/staff_menu.dart';
import 'package:resto_core/resto_core.dart';

import 'widget_test.dart' show FakeHttp, Feed, launch;

class MenuHttp extends FakeHttp {
  String member = 'manager';
  int? failure;
  bool offline = false;
  Completer<void>? block;
  final writes = <RequestOptions>[];
  final item = <String, dynamic>{
    'id': 31,
    'category_id': 3,
    'version': 1,
    'is_available': true,
    'is_archived': false,
    'name': {'az': 'Plov', 'en': 'Pilaf'},
    'description': {'az': '', 'en': ''},
    'price_minor': 1800,
    'discount_percent': 15,
    'discounted_price_minor': 1530,
    'image_url': null,
  };
  Map<String, dynamic> get response => {
    'data': {
      'role': member,
      'restaurant_id': 7,
      'categories': [
        {
          'id': 3,
          'name': 'Main',
          'items': [if (item['category_id'] == 3) item],
        },
        {
          'id': 4,
          'name': 'Drinks',
          'items': [if (item['category_id'] == 4) item],
        },
      ],
    },
  };
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    if (!o.path.startsWith('staff/menu')) return super.fetch(o, stream, cancel);
    ResponseBody reply(int code, Object? data) => ResponseBody.fromString(
      code == 204 ? '' : jsonEncode(data),
      code,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
    if (offline) {
      throw DioException.connectionError(
        requestOptions: o,
        reason: 'not for display',
      );
    }
    if (o.method != 'GET') writes.add(o);
    if (failure != null) return reply(failure!, {'message': 'private failure'});
    if (o.method == 'GET') return reply(200, response);
    if (block != null) await block!.future;
    if (o.method == 'DELETE') {
      item.addAll({'is_archived': true, 'is_available': false});
      return reply(204, null);
    }
    final data = o.data as Map;
    if (o.method == 'POST') {
      item.addAll({
        'discount_percent': null,
        'description': {'az': ''},
      });
    }
    item.addAll(Map<String, dynamic>.from(data));
    item['version'] = (item['version'] as int) + 1;
    final percent = item['discount_percent'] as int?;
    item['discounted_price_minor'] = percent == null
        ? null
        : ((item['price_minor'] as int) * (100 - percent) + 50) ~/ 100;
    return reply(o.method == 'POST' ? 201 : 200, {'data': item});
  }
}

Finder key(String id) => find.byKey(ValueKey(id));
Future<void> tap(WidgetTester t, String id) async {
  await t.ensureVisible(key(id));
  await t.pumpAndSettle();
  await t.tap(key(id));
  await t.pumpAndSettle();
}

Future<void> start(WidgetTester t, MenuHttp h, {String lang = 'en'}) async {
  await launch(t, h, feed: Feed(), language: lang);
  await tap(t, 'toggle-menu');
}

void main() {
  test('price uses exact qepik with no exponent, signs or rounding', () {
    for (final row in {
      '0,01': 1,
      '1.1': 110,
      '21474836.47': 2147483647,
      '19': 1900,
    }.entries) {
      expect(parseMenuPrice(row.key), row.value);
    }
    for (final bad in [
      '',
      '0',
      '-1',
      '0.0001',
      '1e3',
      '21474836.48',
      '1,2.3',
      '1 000',
      'NaN',
    ]) {
      expect(parseMenuPrice(bad), isNull);
    }
  });
  test('reject foreign, inconsistent, duplicate and unrecognized roles', () {
    final h = MenuHttp();
    expect(() => StaffMenu.parse(6, h.response), throwsA(isA<AppError>()));
    h.member = 'admin';
    expect(() => StaffMenu.parse(7, h.response), throwsA(isA<AppError>()));
    h.member = 'owner';
    final duplicate = h.response;
    duplicate['data']['categories'].add(duplicate['data']['categories'].first);
    expect(() => StaffMenu.parse(7, duplicate), throwsA(isA<AppError>()));
    h.item['discounted_price_minor'] = 99;
    expect(() => StaffMenu.parse(7, h.response), throwsA(isA<AppError>()));
  });
  for (final lang in ['az', 'ru', 'en']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('$lang portrait phone menu round trip at ${scale}x', (
        t,
      ) async {
        final h = MenuHttp()..member = 'kitchen';
        await launch(t, h, language: lang, scale: scale);
        t.view.physicalSize = const Size(320, 700);
        await t.pumpAndSettle();
        await tap(t, 'toggle-menu');
        expect(key('menu-toggle-31'), findsOneWidget);
        expect(key('menu-edit-31'), findsNothing);
        await tap(t, 'toggle-menu');
        expect(key('advance-1'), findsOneWidget);
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
      });
    }
    testWidgets('kitchen has a single versioned switch in $lang', (t) async {
      final h = MenuHttp()..member = 'kitchen';
      await start(t, h, lang: lang);
      for (final id in ['menu-edit-31', 'menu-archive-31', 'menu-add']) {
        expect(key(id), findsNothing);
      }
      expect(find.text(lang == 'en' ? 'Pilaf' : 'Plov'), findsOneWidget);
      await tap(t, 'menu-toggle-31');
      expect(h.writes.single.headers['If-Match'], '"1"');
      expect(h.writes.single.data, {'is_available': false});
      expect(
        find.text(
          {'en': 'Sold out', 'az': 'Qurtarıb', 'ru': 'Закончилось'}[lang]!,
        ),
        findsOneWidget,
      );
      await tap(t, 'toggle-menu');
      expect(key('menu-toggle-31'), findsNothing);
    });
  }
  testWidgets('manager changes price and sale then confirms archive', (
    t,
  ) async {
    final h = MenuHttp();
    await start(t, h);
    await tap(t, 'menu-edit-31');
    await t.enterText(key('menu-price'), '20,03');
    await t.enterText(key('menu-sale'), '');
    await tap(t, 'menu-save');
    expect(h.writes.single.data, {
      'price_minor': 2003,
      'discount_percent': null,
    });
    await tap(t, 'menu-archive-31');
    expect(h.writes.length, 1);
    await tap(t, 'confirm-archive');
    expect(h.writes.last.method, 'DELETE');
    expect(h.writes.last.headers['If-Match'], '"2"');
    expect(key('menu-toggle-31'), findsNothing);
  });
  testWidgets('owner adds an AZ item to the selected empty category', (
    t,
  ) async {
    final h = MenuHttp()..member = 'owner';
    await start(t, h);
    await t.tap(find.text('Drinks'));
    await t.pumpAndSettle();
    await tap(t, 'menu-add');
    await t.enterText(key('menu-price'), '2.50');
    await tap(t, 'menu-save');
    expect(h.writes, isEmpty);
    await t.ensureVisible(key('menu-name-az'));
    await t.enterText(key('menu-name-az'), 'Su');
    await tap(t, 'menu-save');
    expect(h.writes.single.method, 'POST');
    expect(h.writes.single.data['name'], {'az': 'Su'});
    expect(h.writes.single.data['category_id'], 4);
    expect(h.writes.single.data['price_minor'], 250);
  });
  for (final code in [403, 409, 412, 422]) {
    testWidgets('write error $code does not replay or expose server text', (
      t,
    ) async {
      final h = MenuHttp();
      await start(t, h);
      h.failure = code;
      await tap(t, 'menu-toggle-31');
      expect(h.writes.length, 1);
      expect(find.text('private failure'), findsNothing);
      expect(
        find.textContaining(
          code == 422
              ? 'Check the name'
              : code == 403
              ? 'permission'
              : 'has changed',
        ),
        findsOneWidget,
      );
      if (code != 422) expect(key('menu-edit-31'), findsNothing);
    });
  }
  testWidgets('offline read and revoked membership clear menu data', (t) async {
    final h = MenuHttp()..offline = true;
    await start(t, h);
    expect(find.textContaining('Cannot connect'), findsOneWidget);
    h.offline = false;
    await t.tap(find.text('Refresh'));
    await t.pumpAndSettle();
    expect(find.text('Pilaf'), findsOneWidget);
    h.failure = 403;
    await tap(t, 'menu-reload');
    expect(find.text('Pilaf'), findsNothing);
    expect(key('toggle-menu'), findsNothing);
  });
  testWidgets('duplicate tap and late response after leaving panel', (t) async {
    final h = MenuHttp()..block = Completer<void>();
    await start(t, h);
    await t.tap(key('menu-toggle-31'));
    for (var i = 0; i < 10 && h.writes.isEmpty; i++) {
      await t.pump(const Duration(milliseconds: 20));
    }
    expect(h.writes.length, 1);
    await t.tap(key('menu-toggle-31'));
    await t.pump();
    await t.tap(key('toggle-menu'));
    await t.pump();
    h.block!.complete();
    await t.pumpAndSettle();
    expect(h.writes.length, 1);
    expect(find.text('Pilaf'), findsNothing);
    expect(t.takeException(), isNull);
  });
}
