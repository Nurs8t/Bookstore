import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

abstract interface class AddressLookup {
  Future<String?> addressOf(double latitude, double longitude);
}

class GeocodingAddressLookup implements AddressLookup {
  const GeocodingAddressLookup();

  @override
  Future<String?> addressOf(double latitude, double longitude) async {
    try {
      final places = await placemarkFromCoordinates(latitude, longitude)
          .timeout(const Duration(seconds: 8));
      if (places.isEmpty) return null;
      return formatPlacemark(places.first);
    } catch (e) {
      debugPrint('Мекенжайды анықтау мүмкін болмады: $e');
      return null;
    }
  }
}

String? formatPlacemark(Placemark p) {
  String? clean(String? s) {
    final v = s?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  final street = clean(p.thoroughfare);
  final house = clean(p.subThoroughfare);
  final city = clean(p.locality) ?? clean(p.administrativeArea);

  final parts = <String>[
    if (street != null) street,
    if (street != null && house != null) house,
    if (street == null) ...[
      if (clean(p.subLocality) != null) clean(p.subLocality)!
      else if (clean(p.name) != null && clean(p.name) != city) clean(p.name)!,
    ],
    if (city != null) city,
    if (city == null && clean(p.country) != null) clean(p.country)!,
  ];
  final unique = <String>[];
  for (final part in parts) {
    if (!unique.contains(part)) unique.add(part);
  }
  return unique.isEmpty ? null : unique.join(', ');
}
