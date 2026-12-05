import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/restaurant.dart';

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
        locationSettings: const LocationSettings(
          // A single foreground GPS fix also works without a network provider.
          // Approximate-only OS grants remain respected by the native plugin.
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
