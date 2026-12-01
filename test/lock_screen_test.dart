import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kazakh_book_shop/blocs/auth/auth_cubit.dart';
import 'package:kazakh_book_shop/providers/settings_provider.dart';
import 'package:kazakh_book_shop/screens/lock_screen.dart';
import 'package:kazakh_book_shop/services/biometric_service.dart';
import 'package:kazakh_book_shop/services/session_store.dart';

/// Face ID құлпы: нағыз Face ID-сіз, жалған сервиспен барлық сценарий.
void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Widget app(BiometricService biometrics) => BlocProvider(
        create: (_) => AuthCubit(
          restoredSession: Session(
            token: 'test-token-1234567890abcdef',
            email: 'nurs@narxoz.kz',
            username: 'Нұрсейіт',
            createdAt: DateTime(2026, 12, 2),
          ),
        ),
        child: MaterialApp(
          home: LockScreen(
            biometrics: biometrics,
            next: (_) => const Scaffold(body: Text('КАТАЛОГ')),
          ),
        ),
      );

  testWidgets('Face ID сәтті → келесі экран ашылады', (tester) async {
    final fake = _FakeBiometrics(result: const BiometricSuccess());
    await tester.pumpWidget(app(fake));
    await tester.pumpAndSettle();

    expect(fake.calls, 1); // экран ашылғанда өзі сұрады
    expect(find.text('КАТАЛОГ'), findsOneWidget);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('Сәтсіз → құлып қалады, хабар шығады, қайта басуға болады', (tester) async {
    final fake = _FakeBiometrics(result: const BiometricFailed());
    await tester.pumpWidget(app(fake));
    await tester.pumpAndSettle();

    expect(find.text('КАТАЛОГ'), findsNothing);
    expect(find.text('Расталмады. Қайталап көріңіз.'), findsOneWidget);
    expect(find.text('Нұрсейіт'), findsOneWidget);

    fake.result = const BiometricSuccess();
    await tester.tap(find.byTooltip('Face ID арқылы ашу'));
    await tester.pumpAndSettle();
    expect(fake.calls, 2);
    expect(find.text('КАТАЛОГ'), findsOneWidget);
  });

  testWidgets('Биометрия жоқ құрылғы → Face ID сұралмайды, құпиясөзге жол бар', (tester) async {
    final fake = _FakeBiometrics(kind: BiometricKind.none, result: const BiometricSuccess());
    await tester.pumpWidget(app(fake));
    await tester.pumpAndSettle();

    expect(fake.calls, 0);
    expect(find.textContaining('бапталмаған'), findsOneWidget);
    expect(find.text('Құпиясөзбен / басқа аккаунтпен кіру'), findsOneWidget);
  });

  testWidgets('Тым көп әрекет (LockedOut) → түсінікті хабар', (tester) async {
    await tester.pumpWidget(app(_FakeBiometrics(result: const BiometricLockedOut())));
    await tester.pumpAndSettle();
    expect(find.textContaining('Тым көп сәтсіз әрекет'), findsOneWidget);
  });

  testWidgets('«Құпиясөзбен кіру» → сессия жабылады, кіру экраны', (tester) async {
    await tester.pumpWidget(app(_FakeBiometrics(result: const BiometricFailed())));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Құпиясөзбен / басқа аккаунтпен кіру'));
    await tester.pumpAndSettle();

    expect(find.byType(LockScreen), findsNothing);
    expect(find.text('Аккаунтыңызға кіріңіз'), findsOneWidget);
    expect(await SessionStore().read(), isNull);
  });

  group('Баптау: biometric_lock', () {
    test('Әдепкі — өшірулі', () async {
      expect(SettingsProvider(await SharedPreferences.getInstance()).biometricLock, isFalse);
    });

    test('Қосылған мән қайта ашқанда сақталады', () async {
      final prefs = await SharedPreferences.getInstance();
      await SettingsProvider(prefs).setBiometricLock(true);
      expect(prefs.getBool('biometric_lock'), isTrue);
      expect(SettingsProvider(prefs).biometricLock, isTrue);
    });
  });
}

class _FakeBiometrics implements BiometricService {
  _FakeBiometrics({this.kind = BiometricKind.faceId, required this.result});

  final BiometricKind kind;
  BiometricResult result;
  int calls = 0;

  @override
  Future<BiometricKind> availableKind() async => kind;

  @override
  Future<BiometricResult> authenticate(String reason) async {
    calls++;
    return result;
  }
}
