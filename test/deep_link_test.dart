import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kazakh_book_shop/models/book.dart';
import 'package:kazakh_book_shop/services/deep_link_service.dart';

/// Deep Linking: narxoz://store/product/{id} → кітап беті.
void main() {
  group('bookIdFromUri', () {
    test('Дұрыс сілтеме → id', () {
      expect(bookIdFromUri(Uri.parse('narxoz://store/product/2')), '2');
      expect(bookIdFromUri(Uri.parse('narxoz://store/product/12/')), '12');
      expect(bookIdFromUri(Uri.parse('NARXOZ://Store/product/5')), '5');
    });

    test('Басқа сілтемелер → null', () {
      expect(bookIdFromUri(Uri.parse('narxoz://store/cart')), isNull);
      expect(bookIdFromUri(Uri.parse('narxoz://store/product/')), isNull);
      expect(bookIdFromUri(Uri.parse('narxoz://store/product/2/extra')), isNull);
      expect(bookIdFromUri(Uri.parse('https://narxoz.kz/product/2')), isNull);
      expect(bookIdFromUri(Uri.parse('narxoz://store/product/%3Cscript%3E')), isNull);
    });
  });

  group('DeepLinkService', () {
    final service = DeepLinkService.instance;
    late List<String> lookedUp;

    setUp(() {
      service.resetForTest();
      lookedUp = [];
      service.findBook = (id) async {
        lookedUp.add(id);
        return id == '2' ? _abai : null;
      };
      service.detailBuilder = (book) => Scaffold(body: Text('ДЕТАЛЬ: ${book.title}'));
    });
    tearDown(service.resetForTest);

    Widget app() => MaterialApp(
          navigatorKey: DeepLinkService.navigatorKey,
          scaffoldMessengerKey: DeepLinkService.messengerKey,
          home: const Scaffold(body: Text('КАТАЛОГ')),
        );

    testWidgets('Сілтеме келсе — кітап беті ашылады', (tester) async {
      await tester.pumpWidget(app());
      service.handle(Uri.parse('narxoz://store/product/2'));
      await tester.pumpAndSettle();

      expect(find.text('ДЕТАЛЬ: Абай жолы'), findsOneWidget);
    });

    testWidgets('Бір сілтеме қатарынан екі рет келсе — бір рет ашылады', (tester) async {
      await tester.pumpWidget(app());
      service.handle(Uri.parse('narxoz://store/product/2'));
      service.handle(Uri.parse('narxoz://store/product/2'));
      await tester.pumpAndSettle();

      expect(lookedUp, ['2']);
    });

    testWidgets('Кітап жоқ — хабар шығады, экран өзгермейді', (tester) async {
      await tester.pumpWidget(app());
      service.handle(Uri.parse('narxoz://store/product/999'));
      await tester.pumpAndSettle();

      expect(find.text('КАТАЛОГ'), findsOneWidget);
      expect(find.text('Кітап табылмады (id: 999)'), findsOneWidget);
    });

    testWidgets('Танылмаған сілтеме — хабар', (tester) async {
      await tester.pumpWidget(app());
      service.handle(Uri.parse('narxoz://store/cart'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Сілтеме танылмады'), findsOneWidget);
      expect(lookedUp, isEmpty);
    });

    testWidgets('Face ID құлпы тұрса — күтеді, құлып ашылғанда ашылады', (tester) async {
      await tester.pumpWidget(app());
      service.lockForTest(); // қолданба Face ID құлпымен ашылды
      service.handle(Uri.parse('narxoz://store/product/2'));
      await tester.pumpAndSettle();
      expect(find.text('ДЕТАЛЬ: Абай жолы'), findsNothing);

      service.unlock();
      await tester.pumpAndSettle();
      expect(find.text('ДЕТАЛЬ: Абай жолы'), findsOneWidget);
    });
  });
}

const _abai = Book(
  id: '2',
  title: 'Абай жолы',
  author: 'Мұхтар Әуезов',
  price: 3500,
  rating: 5,
  reviewsCount: 1,
  imagePath: '',
  synopsis: '',
  category: 'Роман-эпопея',
  tags: [],
);
