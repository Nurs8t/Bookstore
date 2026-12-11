/// Open Library каталогындағы бір шығарма (work).
/// Дереккөзі: GET https://openlibrary.org/search.json — нағыз бұлттық REST API.
class OpenLibraryWork {
  final String key; // "/works/OL45804W"
  final String title;
  final List<String> authors;
  final int? firstPublishYear;
  final int editionCount;
  final List<String> languages; // MARC кодтары: "kaz", "rus", "eng"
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

  /// Сыртқы API — өрістер жетіспеуі немесе басқа түрде келуі мүмкін, сондықтан
  /// әр өріс қауіпсіз оқылады: `as num?` → toInt(), тізімдер тек String-тен.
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

  /// Мұқаба (Open Library Covers API). Жоқ болса — null.
  String? get coverUrl => coverId == null ? null : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg';

  /// Open Library-дегі беті.
  String get webUrl => 'https://openlibrary.org$key';

  /// Қазақ тілінде басылымы бар ма.
  bool get hasKazakh => languages.contains('kaz');
}

/// Іздеу нәтижесі: табылған жалпы саны және алғашқы шығармалар.
class OpenLibraryResult {
  final int total;
  final List<OpenLibraryWork> works;

  /// Қай сұраныс бойынша табылды (экранда көрсету үшін).
  final String query;

  const OpenLibraryResult({required this.total, required this.works, required this.query});
}
