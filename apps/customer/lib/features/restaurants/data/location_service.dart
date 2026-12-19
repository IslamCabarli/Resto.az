import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:resto_core/resto_core.dart';

enum LocationIssue { disabled, denied, deniedForever, unavailable }

class LocationFailure implements Exception {
  const LocationFailure(this.issue);
  final LocationIssue issue;
}

abstract interface class LocationService {
  Future<Coordinates> locate();
}

final locationServiceProvider = Provider<LocationService>(
  (ref) => const DeviceLocationService(),
);

class DeviceLocationService implements LocationService {
  const DeviceLocationService();
  @override
  Future<Coordinates> locate() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw const LocationFailure(LocationIssue.disabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw const LocationFailure(LocationIssue.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        throw const LocationFailure(LocationIssue.denied);
      }
      final position = await Geolocator.getCurrentPosition(
        // Use Android's native manager: no Play Services accuracy/crowdsourcing
        // opt-in is needed for a foreground restaurant proximity lookup.
        locationSettings: defaultTargetPlatform == TargetPlatform.android
            ? AndroidSettings(
                forceLocationManager: true,
                accuracy: LocationAccuracy.high,
                timeLimit: const Duration(seconds: 15),
              )
            : const LocationSettings(
                accuracy: LocationAccuracy.high,
                timeLimit: Duration(seconds: 15),
              ),
      );
      return Coordinates(position.latitude, position.longitude);
    } on LocationFailure {
      rethrow;
    } catch (_) {
      throw const LocationFailure(LocationIssue.unavailable);
    }
  }
}
