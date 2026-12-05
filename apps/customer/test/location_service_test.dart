import 'dart:async';

import 'package:customer/features/restaurants/data/location_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

class FakeGeolocation extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  LocationPermission requestedPermission = LocationPermission.whileInUse;
  int requests = 0, fixes = 0;
  bool timeout = false;
  LocationSettings? settings;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return requestedPermission;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    fixes++;
    settings = locationSettings;
    if (timeout) throw TimeoutException('Simulated');
    return Position(
      longitude: 49.892,
      latitude: 40.3777,
      timestamp: DateTime(2026),
      accuracy: 50,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}

void main() {
  late GeolocatorPlatform original;
  late FakeGeolocation fake;
  setUp(() {
    original = GeolocatorPlatform.instance;
    fake = FakeGeolocation();
    GeolocatorPlatform.instance = fake;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });
  tearDown(() {
    GeolocatorPlatform.instance = original;
    debugDefaultTargetPlatformOverride = null;
  });
  test(
    'Foreground one-shot uses native Android manager without Google opt-in',
    () async {
      expect(fake.fixes, 0);
      final coordinates = await const DeviceLocationService().locate();
      expect(coordinates.latitude, 40.3777);
      expect(fake.fixes, 1);
      final settings = fake.settings! as AndroidSettings;
      expect(settings.forceLocationManager, isTrue);
      expect(settings.timeLimit, const Duration(seconds: 15));
      expect(settings.foregroundNotificationConfig, isNull);
      expect(fake.requests, 0);
    },
  );
  test(
    'Denied permission is requested only on explicit locate and can recover',
    () async {
      fake.permission = LocationPermission.denied;
      await const DeviceLocationService().locate();
      expect(fake.requests, 1);
      expect(fake.fixes, 1);
    },
  );
  test('Disabled and permanent denial never request a position', () async {
    fake.enabled = false;
    await expectLater(
      const DeviceLocationService().locate(),
      throwsA(
        isA<LocationFailure>().having(
          (f) => f.issue,
          'issue',
          LocationIssue.disabled,
        ),
      ),
    );
    fake.enabled = true;
    fake.permission = LocationPermission.deniedForever;
    await expectLater(
      const DeviceLocationService().locate(),
      throwsA(
        isA<LocationFailure>().having(
          (f) => f.issue,
          'issue',
          LocationIssue.deniedForever,
        ),
      ),
    );
    expect(fake.fixes, 0);
    expect(fake.requests, 0);
  });
  test(
    'Permission rejection and timeout become structured optional failures',
    () async {
      fake.permission = LocationPermission.denied;
      fake.requestedPermission = LocationPermission.denied;
      await expectLater(
        const DeviceLocationService().locate(),
        throwsA(
          isA<LocationFailure>().having(
            (f) => f.issue,
            'issue',
            LocationIssue.denied,
          ),
        ),
      );
      expect(fake.fixes, 0);
      fake.permission = LocationPermission.whileInUse;
      fake.timeout = true;
      await expectLater(
        const DeviceLocationService().locate(),
        throwsA(
          isA<LocationFailure>().having(
            (f) => f.issue,
            'issue',
            LocationIssue.unavailable,
          ),
        ),
      );
    },
  );
}
