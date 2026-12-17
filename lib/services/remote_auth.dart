enum RemoteAuthError {
  invalidCredentials,
  emailInUse,
  weakPassword,
  invalidEmail,
  tooManyRequests,
  network,
  other,
}

class RemoteAuthException implements Exception {
  const RemoteAuthException(this.kind, this.message);

  final RemoteAuthError kind;
  final String message;

  @override
  String toString() => 'RemoteAuthException($kind, $message)';
}

abstract interface class RemoteAuth {
  Future<String> signIn(String email, String password);

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
  });

  Future<void> signOut();
}
