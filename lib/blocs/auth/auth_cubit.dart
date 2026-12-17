import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../services/account_store.dart';
import '../../services/remote_auth.dart';
import '../../services/session_store.dart';

part 'auth_state.dart';

/// Кіру күйінің машинасы (Cubit):
///
///   AuthInitial ──login()──▶ AuthLoading ──┬──▶ AuthSuccess(username, email)
///                                          └──▶ AuthError(message)
///   AuthSuccess ──logout()──▶ AuthInitial
///
/// Кіруге тек тіркелу формасында жасалған аккаунттармен болады
/// (AccountStore: құпиясөздің тұзды хэші).
///
/// Cubit — оқиғасыз (event) жеңіл BLoC: UI әдісті тікелей шақырады,
/// Cubit emit() арқылы жаңа күй шығарады.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit({
    this.delay = const Duration(milliseconds: 1500),
    AccountStore? accounts,
    SessionStore? sessions,
    Session? restoredSession,
    RemoteAuth? remote,
  })  : _accounts = accounts ?? AccountStore(),
        _remote = remote,
        _sessions = sessions ?? SessionStore(),
        // main() ішінде Keychain/KeyStore-дан оқылған сессия болса — бірден кірген күйде.
        super(restoredSession == null
            ? const AuthInitial()
            : AuthSuccess(username: restoredSession.username, email: restoredSession.email));

  final AccountStore _accounts;
  final SessionStore _sessions;
  final RemoteAuth? _remote;

  bool get usesCloud => _remote != null;

  /// Сервер сұранысының симуляциясы (тесттерде қысқартуға болады).
  final Duration delay;

  Future<void> login(String email, String password) async {
    final cleanEmail = email.trim().toLowerCase();

    // Бос өрістерді форма өзі тексереді (validator). Мұнда әрқашан
    // Loading → Success/Error реті: екі бірдей AuthError қатар келсе,
    // Equatable оларды тең санап, екіншісін шығармас еді (SnackBar көрінбейді).
    emit(const AuthLoading());
    await Future<void>.delayed(delay); // "желі" кідірісі

    final remote = _remote;
    if (remote != null) {
      try {
        final cloudName = await remote.signIn(cleanEmail, password);
        await _cacheLocally(cleanEmail, password, cloudName);
        await _saveSession(cleanEmail, cloudName);
        emit(AuthSuccess(username: cloudName, email: cleanEmail));
        return;
      } on RemoteAuthException catch (e) {
        if (e.kind == RemoteAuthError.tooManyRequests || e.kind == RemoteAuthError.invalidEmail) {
          emit(AuthError(e.message));
          return;
        }
        debugPrint('Firebase кіру сәтсіз (${e.kind}) — жергілікті аккаунтты тексереміз');
      } catch (e) {
        debugPrint('Firebase қолжетімсіз: $e');
      }
    }

    // Тіркелген аккаунт: құпиясөздің хэшін сақталған хэшпен салыстырамыз
    String? name;
    try {
      name = await _accounts.verify(cleanEmail, password);
    } catch (e) {
      debugPrint('Аккаунтты тексеру мүмкін болмады: $e');
    }

    if (name != null) {
      if (remote != null) _syncToCloud(remote, cleanEmail, password, name);
      await _saveSession(cleanEmail, name);
      emit(AuthSuccess(username: name, email: cleanEmail));
      return;
    }

    // Қай жері қате екенін нақты айтамыз: аккаунт жоқ па, әлде құпиясөз қате ме.
    // Аккаунттар осы құрылғыда сақталады (сервер жоқ), сондықтан басқа құрылғыда
    // немесе симуляторда тіркелген аккаунт мұнда табылмайды.
    var known = false;
    try {
      known = await _accounts.exists(cleanEmail);
    } catch (e) {
      debugPrint('Аккаунтты іздеу мүмкін болмады: $e');
    }
    if (remote != null && !known) {
      emit(const AuthError(invalidCredentials));
      return;
    }
    emit(AuthError(known ? wrongPassword : accountNotFound));
  }

  static const String invalidCredentials = 'Email немесе құпиясөз қате';

  static const String wrongPassword = 'Құпиясөз қате';
  static const String accountNotFound =
      'Бұл email осы құрылғыда тіркелмеген. Алдымен «Тіркелу» арқылы аккаунт жасаңыз.';

  /// Тіркелу: аккаунтты сақтап, бірден кірген күйге өтеміз.
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final remote = _remote;
    if (remote != null) {
      try {
        await remote.register(email: cleanEmail, password: password, fullName: fullName.trim());
      } on RemoteAuthException catch (e) {
        if (e.kind != RemoteAuthError.network) {
          emit(AuthError(e.message));
          return;
        }
        debugPrint('Интернет жоқ — аккаунт әзірге тек осы құрылғыда');
      } catch (e) {
        debugPrint('Firebase қолжетімсіз: $e');
      }
    }
    await _accounts.register(email: cleanEmail, password: password, fullName: fullName);
    await _saveSession(cleanEmail, fullName.trim());
    emit(AuthSuccess(username: fullName.trim(), email: cleanEmail));
  }

  /// Шығу: шифрланған қоймадағы токенді өшіреміз.
  Future<void> logout() async {
    try {
      await _remote?.signOut();
    } catch (e) {
      debugPrint('Firebase-тен шығу мүмкін болмады: $e');
    }
    try {
      await _sessions.clear();
    } catch (e) {
      debugPrint('Сессияны өшіру мүмкін болмады: $e');
    }
    emit(const AuthInitial());
  }

  Future<void> _cacheLocally(String email, String password, String name) async {
    try {
      await _accounts.register(email: email, password: password, fullName: name);
    } catch (e) {
      debugPrint('Аккаунтты құрылғыда сақтау мүмкін болмады: $e');
    }
  }

  void _syncToCloud(RemoteAuth remote, String email, String password, String name) {
    remote
        .register(email: email, password: password, fullName: name)
        .catchError((Object e) => debugPrint('Аккаунт бұлтқа көшірілмеді: $e'));
  }

  /// Сессия токенін Keychain/KeyStore-ға жазу. Қойма қолжетімсіз болса,
  /// кіру бәрібір сәтті — тек келесі жолы қайта кіру керек болады.
  Future<void> _saveSession(String email, String username) async {
    try {
      await _sessions.create(email: email, username: username);
    } catch (e) {
      debugPrint('Сессияны сақтау мүмкін болмады: $e');
    }
  }
}
