import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kazakh_book_shop/blocs/auth/auth_cubit.dart';
import 'package:kazakh_book_shop/services/account_store.dart';
import 'package:kazakh_book_shop/services/firebase_auth_gateway.dart' show mapFirebaseError;
import 'package:kazakh_book_shop/services/remote_auth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  AuthCubit build(_FakeCloud cloud) => AuthCubit(delay: Duration.zero, remote: cloud);

  test('Firebase қате кодтары түсінікті хабарға айналады', () {
    expect(mapFirebaseError('invalid-credential').kind, RemoteAuthError.invalidCredentials);
    expect(mapFirebaseError('email-already-in-use').kind, RemoteAuthError.emailInUse);
    expect(mapFirebaseError('weak-password').kind, RemoteAuthError.weakPassword);
    expect(mapFirebaseError('network-request-failed').kind, RemoteAuthError.network);
    expect(mapFirebaseError('something-new').message, contains('something-new'));
  });

  test('Бұлтта тіркелу → басқа құрылғыда (жергілікті дерек жоқ) бұлт арқылы кіру', () async {
    final cloud = _FakeCloud();
    final phone = build(cloud);
    await phone.register(email: 'nurs@narxoz.kz', password: 'qwerty1', fullName: 'Нұрсейіт');
    expect(cloud.users['nurs@narxoz.kz'], isNotNull);

    FlutterSecureStorage.setMockInitialValues({}); // «басқа құрылғы»: Keychain бос
    final simulator = build(cloud);
    await simulator.login('nurs@narxoz.kz', 'qwerty1');
    expect(simulator.state, const AuthSuccess(username: 'Нұрсейіт', email: 'nurs@narxoz.kz'));
  });

  test('Бұлтта email бос емес → тіркелу қатесі, жергілікті аккаунт жасалмайды', () async {
    final cloud = _FakeCloud()..users['a@b.kz'] = ('x', 'A');
    final cubit = build(cloud);
    await cubit.register(email: 'a@b.kz', password: 'qwerty1', fullName: 'A');
    expect(cubit.state, isA<AuthError>());
    expect(await AccountStore().exists('a@b.kz'), isFalse);
  });

  test('Интернет жоқ → тіркелу құрылғыда сақталады, кіру жергілікті жұмыс істейді', () async {
    final cloud = _FakeCloud()..offline = true;
    final cubit = build(cloud);
    await cubit.register(email: 'off@narxoz.kz', password: 'qwerty1', fullName: 'Офлайн');
    expect(cubit.state, const AuthSuccess(username: 'Офлайн', email: 'off@narxoz.kz'));

    await cubit.logout();
    await cubit.login('off@narxoz.kz', 'qwerty1');
    expect(cubit.state, const AuthSuccess(username: 'Офлайн', email: 'off@narxoz.kz'));
  });

  test('Қате құпиясөз (бұлт та, құрылғы да білмейді) → «Email немесе құпиясөз қате»', () async {
    final cubit = build(_FakeCloud());
    await cubit.login('nobody@narxoz.kz', 'wrong1');
    expect(cubit.state, const AuthError(AuthCubit.invalidCredentials));
  });

  test('Тек құрылғыда бар ескі аккаунт кіргенде бұлтқа көшіріледі', () async {
    await AccountStore().register(email: 'old@narxoz.kz', password: 'pass123', fullName: 'Ескі');
    final cloud = _FakeCloud();
    final cubit = build(cloud);
    await cubit.login('old@narxoz.kz', 'pass123');
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state, const AuthSuccess(username: 'Ескі', email: 'old@narxoz.kz'));
    expect(cloud.users['old@narxoz.kz'], isNotNull);
  });

  test('Шыққанда бұлттан да шығады', () async {
    final cloud = _FakeCloud();
    final cubit = build(cloud);
    await cubit.logout();
    expect(cloud.signedOut, isTrue);
  });
}

class _FakeCloud implements RemoteAuth {
  final Map<String, (String password, String name)> users = {};
  bool offline = false;
  bool signedOut = false;

  void _checkOnline() {
    if (offline) throw const RemoteAuthException(RemoteAuthError.network, 'Интернет жоқ');
  }

  @override
  Future<String> signIn(String email, String password) async {
    _checkOnline();
    final user = users[email];
    if (user == null || user.$1 != password) {
      throw const RemoteAuthException(RemoteAuthError.invalidCredentials, 'Email немесе құпиясөз қате');
    }
    return user.$2;
  }

  @override
  Future<void> register({required String email, required String password, required String fullName}) async {
    _checkOnline();
    if (users.containsKey(email)) {
      throw const RemoteAuthException(RemoteAuthError.emailInUse, 'Бұл email бұрын тіркелген');
    }
    users[email] = (password, fullName);
  }

  @override
  Future<void> signOut() async => signedOut = true;
}
