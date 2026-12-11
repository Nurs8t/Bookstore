import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:kazakh_book_shop/models/open_library_work.dart';
import 'package:kazakh_book_shop/services/book_api_service.dart' show ApiException;
import 'package:kazakh_book_shop/services/open_library_service.dart';
import 'package:kazakh_book_shop/widgets/open_library_section.dart';

/// Open Library REST API: модель, сервис (MockClient), экрандағы 3 күй.
void main() {
  http.Response ok(Object body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

  final auezovDocs = {
    'numFound': 31,
    'docs': [
      {
        'key': '/works/OL1W',
        'title': 'Abai',
        'author_name': ['Mukhtar Auezov'],
        'first_publish_year': 1942,
        'edition_count': 14,
        'language': ['eng', 'kaz', 'rus'],
        'cover_i': 12345,
      },
      {'key': '/works/OL2W', 'title': 'Path of Abai', 'edition_count': 3},
    ],
  };

  group('transliterateKazakh', () {
    test('Қазақ кирилицасы → латын', () {
      expect(transliterateKazakh('Мұхтар Әуезов'), 'Mukhtar Auezov');
      expect(transliterateKazakh('Ілияс Есенберлин'), 'Ilias Esenberlin');
      expect(transliterateKazakh('Ғабит Мүсірепов'), 'Gabit Musirepov');
      expect(transliterateKazakh('Abai 2'), 'Abai 2');
    });
  });

  group('OpenLibraryWork.fromJson', () {
    test('Толық өрістер', () {
      final w = OpenLibraryWork.fromJson((auezovDocs['docs']! as List)[0] as Map<String, dynamic>);
      expect(w.title, 'Abai');
      expect(w.authors, ['Mukhtar Auezov']);
      expect(w.firstPublishYear, 1942);
      expect(w.editionCount, 14);
      expect(w.hasKazakh, isTrue);
      expect(w.coverUrl, 'https://covers.openlibrary.org/b/id/12345-M.jpg');
      expect(w.webUrl, 'https://openlibrary.org/works/OL1W');
    });

    test('Өрістер жетіспесе немесе түрі басқа болса — құламайды', () {
      final w = OpenLibraryWork.fromJson({
        'key': '/works/OL9W',
        'title': '  ',
        'author_name': ['A', 42, null],
        'first_publish_year': '1999',
        'edition_count': 2.0,
        'cover_i': null,
      });
      expect(w.title, 'Атаусыз');
      expect(w.authors, ['A']);
      expect(w.firstPublishYear, 1999);
      expect(w.editionCount, 2);
      expect(w.coverUrl, isNull);
    });
  });

  group('OpenLibraryService (MockClient)', () {
    test('Нағыз REST сұранысы: /search.json, author параметрі, транслитерация', () async {
      late Uri seen;
      final service = OpenLibraryService(client: MockClient((req) async {
        seen = req.url;
        return ok(auezovDocs);
      }));
      final result = await service.searchAuthor('Мұхтар Әуезов');

      expect(seen.host, 'openlibrary.org');
      expect(seen.path, '/search.json');
      expect(seen.queryParameters['author'], 'Mukhtar Auezov');
      expect(result.total, 31);
      expect(result.works.map((w) => w.title), ['Abai', 'Path of Abai']);
    });

    test('Толық атымен табылмаса — тегімен қайта іздейді', () async {
      final queries = <String>[];
      final service = OpenLibraryService(client: MockClient((req) async {
        final q = req.url.queryParameters['author']!;
        queries.add(q);
        return ok(q == 'Auezov' ? auezovDocs : {'numFound': 0, 'docs': []});
      }));
      final result = await service.searchAuthor('Мұхтар Әуезов');
      expect(queries, ['Mukhtar Auezov', 'Auezov']);
      expect(result.works, hasLength(2));
    });

    test('500 → ApiException', () async {
      final service = OpenLibraryService(client: MockClient((_) async => http.Response('oops', 500)));
      expect(service.searchAuthor('Абай'), throwsA(isA<ApiException>()));
    });

    test('Бүлінген JSON → ApiException', () async {
      final service = OpenLibraryService(client: MockClient((_) async => http.Response('{not json', 200)));
      expect(service.searchAuthor('Абай'), throwsA(isA<ApiException>()));
    });

    test('Интернет жоқ → ApiException', () async {
      final service = OpenLibraryService(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );
      expect(service.searchAuthor('Абай'), throwsA(isA<ApiException>()));
    });
  });

  group('OpenLibrarySection: 3 күй', () {
    Widget app(OpenLibraryService service) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: OpenLibrarySection(author: 'Мұхтар Әуезов', service: service),
            ),
          ),
        );

    testWidgets('Жүктелу → нәтиже', (tester) async {
      await tester.pumpWidget(app(OpenLibraryService(client: MockClient((_) async => ok(auezovDocs)))));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      expect(find.text('Abai'), findsOneWidget);
      expect(find.textContaining('Табылды: 31'), findsOneWidget);
    });

    testWidgets('Қате → «Қайта көру» → нәтиже', (tester) async {
      var fail = true;
      final service = OpenLibraryService(client: MockClient((_) async {
        return fail ? http.Response('down', 503) : ok(auezovDocs);
      }));
      await tester.pumpWidget(app(service));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      expect(find.textContaining('503'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Қайта көру'));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump();
      expect(find.text('Abai'), findsOneWidget);
    });
  });
}
