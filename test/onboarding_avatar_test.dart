import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kazakh_book_shop/providers/avatar_provider.dart';
import 'package:kazakh_book_shop/screens/onboarding_screen.dart';

/// Таныстыру экрандары және профиль суреті (аватар).
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('OnboardingScreen', () {
    Widget app() => MaterialApp(
          home: OnboardingScreen(next: (_) => const Scaffold(body: Text('КІРУ ЭКРАНЫ'))),
        );

    testWidgets('3 бет: «Келесі» → … → «Оқуды бастау» → кіру экраны, белгі сақталады', (tester) async {
      await tester.pumpWidget(app());
      expect(find.text('Оқырмандар қауымы'), findsOneWidget);

      await tester.tap(find.text('Келесі'));
      await tester.pumpAndSettle();
      expect(find.text('Оқу — сұхбат'), findsOneWidget);

      await tester.tap(find.text('Келесі'));
      await tester.pumpAndSettle();
      expect(find.text('Оқырман күнделігі'), findsOneWidget);
      expect(find.text('Оқуды бастау'), findsOneWidget);

      await tester.tap(find.text('Оқуды бастау'));
      await tester.pumpAndSettle();
      expect(find.text('КІРУ ЭКРАНЫ'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(OnboardingScreen.prefsKey), isTrue);
    });

    testWidgets('«Өткізу» бірден кіру экранына апарады', (tester) async {
      await tester.pumpWidget(app());
      await tester.tap(find.text('Өткізу'));
      await tester.pumpAndSettle();
      expect(find.text('КІРУ ЭКРАНЫ'), findsOneWidget);
    });

    testWidgets('Саусақпен сырғытуға болады (PageView)', (tester) async {
      await tester.pumpWidget(app());
      await tester.drag(find.byType(PageView), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('Оқу — сұхбат'), findsOneWidget);
    });
  });

  group('AvatarProvider', () {
    late Directory tmp;
    late Directory photos;

    setUp(() {
      tmp = Directory.systemTemp.createTempSync('avatar_test_');
      photos = Directory(p.join(tmp.path, 'photos'))..createSync();
    });
    tearDown(() => tmp.deleteSync(recursive: true));

    String picked() =>
        (File(p.join(tmp.path, 'image_picker_1.jpg'))..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xD9])).path;

    AvatarProvider build() => AvatarProvider(photosDirectory: () async => photos.path);

    test('Сурет қойылады, тұрақты папкаға көшеді, қайта ашқанда қалпына келеді', () async {
      final avatars = build();
      var notified = 0;
      avatars.addListener(() => notified++);

      await avatars.setFromPicked(picked());
      expect(avatars.hasAvatar, isTrue);
      expect(File(avatars.path!).existsSync(), isTrue);
      expect(p.basename(avatars.path!), startsWith('avatar_'));
      expect(notified, 1);

      final reopened = build();
      await reopened.load();
      expect(reopened.path, avatars.path);
    });

    test('Жаңа сурет қойылса — ескі файл өшеді', () async {
      final avatars = build();
      await avatars.setFromPicked(picked());
      final first = avatars.path!;
      await avatars.setFromPicked(picked());
      expect(File(first).existsSync(), isFalse);
      expect(File(avatars.path!).existsSync(), isTrue);
    });

    test('Өшіру: файл да, сақталған сілтеме де жоқ', () async {
      final avatars = build();
      await avatars.setFromPicked(picked());
      final file = avatars.path!;
      await avatars.remove();

      expect(avatars.hasAvatar, isFalse);
      expect(File(file).existsSync(), isFalse);
      expect((await SharedPreferences.getInstance()).getString(AvatarProvider.prefsKey), isNull);
    });

    test('Файл жоғалып кетсе — аватарсыз ашылады, құламайды', () async {
      SharedPreferences.setMockInitialValues({AvatarProvider.prefsKey: 'avatar_missing.jpg'});
      final avatars = build();
      await avatars.load();
      expect(avatars.hasAvatar, isFalse);
    });
  });
}
