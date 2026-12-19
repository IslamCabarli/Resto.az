import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:resto_core/resto_core.dart';
import 'package:url_launcher/url_launcher.dart';

enum DirectionsApp { googleMaps, waze }

Uri directionsUri(DirectionsApp app, Coordinates location) {
  final destination = '${location.latitude},${location.longitude}';
  return switch (app) {
    DirectionsApp.googleMaps => Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
    }),
    DirectionsApp.waze => Uri.https('waze.com', '/ul', {
      'll': destination,
      'navigate': 'yes',
    }),
  };
}

Uri? restaurantPhoneUri(String? phone) {
  final normalized = phone?.replaceAll(RegExp(r'[\s()\-]'), '') ?? '';
  // Never pass USSD (* / #), query strings or arbitrary server URLs to a dialer.
  return RegExp(r'^\+?[0-9]{5,15}$').hasMatch(normalized)
      ? Uri(scheme: 'tel', path: normalized)
      : null;
}

abstract interface class LinkLauncher {
  Future<bool> launch(Uri uri, LaunchMode mode);
}

class DeviceLinkLauncher implements LinkLauncher {
  const DeviceLinkLauncher();
  @override
  Future<bool> launch(Uri uri, LaunchMode mode) => launchUrl(uri, mode: mode);
}

final linkLauncherProvider = Provider<LinkLauncher>(
  (ref) => const DeviceLinkLauncher(),
);
final restaurantLinksProvider = Provider<RestaurantLinks>(
  (ref) => RestaurantLinks(ref.watch(linkLauncherProvider)),
);

class RestaurantLinks {
  const RestaurantLinks(this.launcher);
  final LinkLauncher launcher;
  Future<bool> _try(Uri uri, LaunchMode mode) async {
    try {
      return await launcher.launch(uri, mode);
    } catch (_) {
      return false;
    }
  }

  Future<bool> directions(DirectionsApp app, Coordinates coordinates) async {
    final uri = directionsUri(app, coordinates);
    // Universal/app link first; no embedded WebView and no location permission.
    if (await _try(uri, LaunchMode.externalNonBrowserApplication)) return true;
    return _try(
      uri,
      LaunchMode.externalApplication,
    ); // Browser if app unavailable.
  }

  Future<bool> phone(String? value) async {
    final uri = restaurantPhoneUri(value);
    return uri != null && await _try(uri, LaunchMode.externalApplication);
  }
}
