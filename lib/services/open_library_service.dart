import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/open_library_work.dart';
import 'book_api_service.dart' show ApiException;

/// Open Library — нағыз бұлттық REST API (Internet Archive, тегін, кілтсіз).
///
///   GET https://openlibrary.org/search.json?q=Mukhtar+Auezov&fields=...&limit=8
///   → 200 { "numFound": 31, "docs": [ { "title": ..., "author_name": [...], ... } ] }
///
/// Біздің каталогтағы авторды әлемдік каталогтан іздейміз: кітап бетінде
/// «Open Library-де» бөлімі сол автордың басқа шығармаларын көрсетеді.
class OpenLibraryService {
  OpenLibraryService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _host = 'openlibrary.org';
  static const Duration _timeout = Duration(seconds: 12);
  static const String _fields = 'key,title,author_name,first_publish_year,edition_count,language,cover_i';

  /// Автордың шығармалары. Open Library-де аттар латынша, сондықтан алдымен
  /// толық аты-жөнін транслитерациялап іздейміз, табылмаса — тек тегін.
  Future<OpenLibraryResult> searchAuthor(String author, {int limit = 8}) async {
    final full = transliterateKazakh(author).trim();
    final first = await _search(full, limit);
    if (first.works.isNotEmpty) return first;

    final surname = full.split(RegExp(r'\s+')).last;
    if (surname.isEmpty || surname == full) return first;
    return _search(surname, limit);
  }

  Future<OpenLibraryResult> _search(String query, int limit) async {
    final uri = Uri.https(_host, '/search.json', {
      'author': query,
      'fields': _fields,
      'limit': '$limit',
      'sort': 'editions', // ең көп басылғандары бірінші
    });

    final http.Response response;
    try {
      response = await _client.get(uri, headers: {
        'Accept': 'application/json',
        // Open Library өтініші: сұраныста қолданба атауы болсын.
        'User-Agent': 'KazakhBookShop/1.0 (Narxoz University student project)',
      }).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('Open Library жауап бермеді (уақыт өтті)');
    } on http.ClientException {
      throw const ApiException('Open Library-ге қосылу мүмкін болмады');
    } catch (e) {
      throw const ApiException('Интернет байланысы жоқ');
    }

    if (response.statusCode != 200) {
      throw ApiException('Open Library қатесі: ${response.statusCode}', statusCode: response.statusCode);
    }

    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final docs = body['docs'] is List ? body['docs'] as List : const [];
      final works = docs
          .whereType<Map<String, dynamic>>()
          .map(OpenLibraryWork.fromJson)
          .where((w) => w.key.isNotEmpty)
          .toList();
      final total = body['numFound'] is num ? (body['numFound'] as num).toInt() : works.length;
      return OpenLibraryResult(total: total, works: works, query: query);
    } on FormatException {
      throw const ApiException('Open Library жауабы түсініксіз');
    } on TypeError {
      throw const ApiException('Open Library жауабы түсініксіз');
    }
  }

  void dispose() => _client.close();
}

/// Қазақ кирилицасы → латын (Open Library-дегі жазылуға жақын):
///   «Мұхтар Әуезов» → «Mukhtar Auezov», «Ілияс Есенберлин» → «Ilias Esenberlin».
String transliterateKazakh(String text) {
  const map = {
    'а': 'a', 'ә': 'a', 'б': 'b', 'в': 'v', 'г': 'g', 'ғ': 'g', 'д': 'd', 'е': 'e', 'ё': 'e',
    'ж': 'zh', 'з': 'z', 'и': 'i', 'й': 'i', 'к': 'k', 'қ': 'k', 'л': 'l', 'м': 'm', 'н': 'n',
    'ң': 'n', 'о': 'o', 'ө': 'o', 'п': 'p', 'р': 'r', 'с': 's', 'т': 't', 'у': 'u', 'ұ': 'u',
    'ү': 'u', 'ф': 'f', 'х': 'kh', 'һ': 'h', 'ц': 'ts', 'ч': 'ch', 'ш': 'sh', 'щ': 'shch',
    'ъ': '', 'ы': 'y', 'і': 'i', 'ь': '', 'э': 'e', 'ю': 'iu', 'я': 'ia',
  };
  final out = StringBuffer();
  var previous = '';
  for (final rune in text.runes) {
    final ch = String.fromCharCode(rune);
    final lower = ch.toLowerCase();
    var latin = map[lower];
    // «ия», «ію» → «ia», «iu» (Ілияс → Ilias, iia емес)
    if (latin != null && (lower == 'я' || lower == 'ю') && 'иіий'.contains(previous)) {
      latin = latin.substring(1);
    }
    previous = lower;
    if (latin == null) {
      out.write(ch);
    } else if (ch != lower && latin.isNotEmpty) {
      out.write(latin[0].toUpperCase() + latin.substring(1)); // бас әріп сақталады
    } else {
      out.write(latin);
    }
  }
  return out.toString();
}
