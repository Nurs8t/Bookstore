class OpenLibraryWork {
  final String key;
  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final int editionCount;
  final List<String> languages;
  final int? coverId;

  const OpenLibraryWork({
    required this.key,
    required this.title,
    this.authors = const [],
    this.firstPublishYear,
    this.editionCount = 0,
    this.languages = const [],
    this.coverId,
  });

  factory OpenLibraryWork.fromJson(Map<String, dynamic> json) {
    List<String> strings(Object? value) =>
        value is List ? value.whereType<String>().toList() : const [];
    int? asInt(Object? value) => value is num ? value.toInt() : int.tryParse('${value ?? ''}');

    return OpenLibraryWork(
      key: json['key'] as String? ?? '',
      title: (json['title'] as String?)?.trim().isNotEmpty == true ? (json['title'] as String).trim() : 'Атаусыз',
      authors: strings(json['author_name']),
      firstPublishYear: asInt(json['first_publish_year']),
      editionCount: asInt(json['edition_count']) ?? 0,
      languages: strings(json['language']),
      coverId: asInt(json['cover_i']),
    );
  }

  String? get coverUrl => coverId == null ? null : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';

  String get webUrl => 'https://openlibrary.org$key';

  bool get hasKazakh => languages.contains('kaz');
}

class OpenLibraryResult {
  final int total;
  final List<OpenLibraryWork> works;

  final String query;

  const OpenLibraryResult({required this.total, required this.works, required this.query});
}
