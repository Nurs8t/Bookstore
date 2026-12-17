class GeoFix {
  final double latitude;
  final double longitude;
  final double accuracy;
  final double altitude;
  final DateTime timestamp;

  const GeoFix({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
    required this.timestamp,
  });

  String get shortLabel => formatCoordinates(latitude, longitude);
}

String formatCoordinates(double lat, double lng, {int digits = 4}) {
  final ns = lat >= 0 ? 'N' : 'S';
  final ew = lng >= 0 ? 'E' : 'W';
  return '${lat.abs().toStringAsFixed(digits)}° $ns, ${lng.abs().toStringAsFixed(digits)}° $ew';
}

class DiaryEntry {
  final int? id;
  final String photoFile;
  final String caption;
  final String? bookTitle;

  final GeoFix? location;

  final String? address;
  final DateTime createdAt;

  const DiaryEntry({
    this.id,
    required this.photoFile,
    required this.caption,
    this.bookTitle,
    this.location,
    this.address,
    required this.createdAt,
  });

  String? get placeLabel => address ?? location?.shortLabel;

  DiaryEntry withId(int newId) => DiaryEntry(
        id: newId,
        photoFile: photoFile,
        caption: caption,
        bookTitle: bookTitle,
        location: location,
        address: address,
        createdAt: createdAt,
      );

  Map<String, Object?> toRow() => {
        if (id != null) 'id': id,
        'photo_file': photoFile,
        'caption': caption,
        'book_title': bookTitle,
        'latitude': location?.latitude,
        'longitude': location?.longitude,
        'accuracy': location?.accuracy,
        'altitude': location?.altitude,
        'located_at': location?.timestamp.millisecondsSinceEpoch,
        'address': address,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory DiaryEntry.fromRow(Map<String, Object?> row) {
    final lat = (row['latitude'] as num?)?.toDouble();
    final lng = (row['longitude'] as num?)?.toDouble();
    final created = DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int? ?? 0);
    return DiaryEntry(
      id: row['id'] as int?,
      photoFile: row['photo_file'] as String? ?? '',
      caption: row['caption'] as String? ?? '',
      bookTitle: row['book_title'] as String?,
      location: lat == null || lng == null
          ? null
          : GeoFix(
              latitude: lat,
              longitude: lng,
              accuracy: (row['accuracy'] as num?)?.toDouble() ?? 0,
              altitude: (row['altitude'] as num?)?.toDouble() ?? 0,
              timestamp: row['located_at'] == null
                  ? created
                  : DateTime.fromMillisecondsSinceEpoch(row['located_at'] as int),
            ),
      address: row['address'] as String?,
      createdAt: created,
    );
  }
}
