import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

enum BiometricKind {
  faceId('Face ID', 'face'),
  fingerprint('Touch ID / саусақ ізі', 'fingerprint'),
  none('Биометрия', 'lock');

  const BiometricKind(this.label, this.iconName);

  final String label;
  final String iconName;
}

sealed class BiometricResult {
  const BiometricResult();
}

final class BiometricSuccess extends BiometricResult {
  const BiometricSuccess();
}

final class BiometricFailed extends BiometricResult {
  const BiometricFailed();
}

final class BiometricUnavailable extends BiometricResult {
  final String message;
  const BiometricUnavailable(this.message);
}

final class BiometricLockedOut extends BiometricResult {
  const BiometricLockedOut();
}

abstract interface class BiometricService {
  Future<BiometricKind> availableKind();
  Future<BiometricResult> authenticate(String reason);
}

class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricKind> availableKind() async {
    try {
      if (!await _auth.isDeviceSupported() || !await _auth.canCheckBiometrics) {
        return BiometricKind.none;
      }
      final types = await _auth.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) return BiometricKind.faceId;
      if (types.isNotEmpty) return BiometricKind.fingerprint;
      return BiometricKind.none;
    } catch (_) {
      return BiometricKind.none;
    }
  }

  @override
  Future<BiometricResult> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      return ok ? const BiometricSuccess() : const BiometricFailed();
    } on PlatformException catch (e) {
      if (e.code.contains('LockedOut')) return const BiometricLockedOut();
      if (e.code == 'NotEnrolled') {
        return const BiometricUnavailable('Құрылғыда Face ID / саусақ ізі тіркелмеген');
      }
      return BiometricUnavailable(e.message ?? e.code);
    } catch (e) {
      return BiometricUnavailable('$e');
    }
  }
}
