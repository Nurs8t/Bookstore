import 'package:geolocator/geolocator.dart';

import '../models/diary_entry.dart';

sealed class LocationResult {
  const LocationResult();
}

final class LocationFound extends LocationResult {
  final GeoFix fix;
  const LocationFound(this.fix);
}

final class LocationServiceDisabled extends LocationResult {
  const LocationServiceDisabled();
}

final class LocationPermissionDenied extends LocationResult {
  const LocationPermissionDenied();
}

final class LocationPermissionDeniedForever extends LocationResult {
  const LocationPermissionDeniedForever();
}

final class LocationFailed extends LocationResult {
  final String message;
  const LocationFailed(this.message);
}

abstract interface class LocationGateway {
  Future<bool> isServiceEnabled();
  Future<LocationPermission> checkPermission();
  Future<LocationPermission> requestPermission();
  Future<GeoFix> currentPosition();
  Future<bool> openLocationSettings();
  Future<bool> openAppSettings();
}

class GeolocatorGateway implements LocationGateway {
  const GeolocatorGateway();

  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermission> checkPermission() => Geolocator.checkPermission();

  @override
  Future<LocationPermission> requestPermission() => Geolocator.requestPermission();

  @override
  Future<GeoFix> currentPosition() async {
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return GeoFix(
      latitude: p.latitude,
      longitude: p.longitude,
      accuracy: p.accuracy,
      altitude: p.altitude,
      timestamp: p.timestamp,
    );
  }

  @override
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}

class LocationService {
  LocationService({LocationGateway? gateway}) : _gw = gateway ?? const GeolocatorGateway();

  final LocationGateway _gw;

  Future<LocationResult> getCurrent() async {
    try {
      if (!await _gw.isServiceEnabled()) return const LocationServiceDisabled();

      var permission = await _gw.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _gw.requestPermission();
      }
      switch (permission) {
        case LocationPermission.denied:
          return const LocationPermissionDenied();
        case LocationPermission.deniedForever:
          return const LocationPermissionDeniedForever();
        case LocationPermission.unableToDetermine:
          return const LocationFailed('Рұқсат күйін анықтау мүмкін болмады');
        case LocationPermission.whileInUse:
        case LocationPermission.always:
          break;
      }

      return LocationFound(await _gw.currentPosition());
    } catch (e) {
      return LocationFailed('Координаттарды алу мүмкін болмады: $e');
    }
  }

  Future<bool> openLocationSettings() => _gw.openLocationSettings();

  Future<bool> openAppSettings() => _gw.openAppSettings();
}
