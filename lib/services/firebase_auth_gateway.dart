import 'package:firebase_auth/firebase_auth.dart';

import 'remote_auth.dart';

class FirebaseAuthGateway implements RemoteAuth {
  FirebaseAuthGateway({FirebaseAuth? auth}) : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  @override
  Future<String> signIn(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = result.user;
      final name = user?.displayName?.trim() ?? '';
      return name.isNotEmpty ? name : email.split('@').first;
    } on FirebaseAuthException catch (e) {
      throw mapFirebaseError(e.code);
    }
  }

  @override
  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      await result.user?.updateDisplayName(fullName);
    } on FirebaseAuthException catch (e) {
      throw mapFirebaseError(e.code);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();
}

RemoteAuthException mapFirebaseError(String code) {
  switch (code) {
    case 'invalid-credential':
    case 'wrong-password':
    case 'user-not-found':
    case 'INVALID_LOGIN_CREDENTIALS':
      return const RemoteAuthException(RemoteAuthError.invalidCredentials, 'Email немесе құпиясөз қате');
    case 'email-already-in-use':
      return const RemoteAuthException(
          RemoteAuthError.emailInUse, 'Бұл email бұрын тіркелген. Кіру бетінен кіріңіз.');
    case 'weak-password':
      return const RemoteAuthException(RemoteAuthError.weakPassword, 'Құпиясөз тым әлсіз (кемінде 6 таңба)');
    case 'invalid-email':
      return const RemoteAuthException(RemoteAuthError.invalidEmail, 'Email дұрыс емес');
    case 'too-many-requests':
      return const RemoteAuthException(
          RemoteAuthError.tooManyRequests, 'Тым көп әрекет. Сәл кейінірек қайталаңыз.');
    case 'network-request-failed':
      return const RemoteAuthException(RemoteAuthError.network, 'Интернет жоқ');
    default:
      return RemoteAuthException(RemoteAuthError.other, 'Firebase қатесі: $code');
  }
}
