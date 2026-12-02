import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';

/// Координаттан адамға түсінікті мекенжай (reverse geocoding):
///   43.238949, 76.889709  →  «Жандосов көшесі, 55, Алматы»
///
/// iOS-та Apple-дың CLGeocoder, Android-та жүйелік Geocoder қолданылады:
/// тегін, API кілті керек емес, бірақ интернет қажет. Интернет болмаса
/// немесе платформа қолдамаса — null (жазба тек координатпен сақталады).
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

/// Placemark → қысқа мекенжай: «көше, үй, қала» (бос бөліктер алынып тасталады).
/// Көше белгісіз болса — аудан немесе орын атауы; қала белгісіз болса — облыс, ел.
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
  // Бірдей бөліктер қайталанбасын (мысалы name == locality).
  final unique = <String>[];
  for (final part in parts) {
    if (!unique.contains(part)) unique.add(part);
  }
  return unique.isEmpty ? null : unique.join(', ');
}
