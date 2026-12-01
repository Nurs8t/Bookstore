import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Биометрия түрі (экрандағы белгіше мен мәтін үшін).
enum BiometricKind {
  faceId('Face ID', 'face'),
  fingerprint('Touch ID / саусақ ізі', 'fingerprint'),
  none('Биометрия', 'lock');

  const BiometricKind(this.label, this.iconName);

  final String label;
  final String iconName;
}

/// Тексеру нәтижесі. Sealed: экран әр жағдайды `switch` арқылы өңдейді.
sealed class BiometricResult {
  const BiometricResult();
}

final class BiometricSuccess extends BiometricResult {
  const BiometricSuccess();
}

/// Пайдаланушы «Болдырмау» басты немесе бет/саусақ сәйкес келмеді.
final class BiometricFailed extends BiometricResult {
  const BiometricFailed();
}

/// Құрылғыда биометрия жоқ немесе бапталмаған (Face ID тіркелмеген).
final class BiometricUnavailable extends BiometricResult {
  final String message;
  const BiometricUnavailable(this.message);
}

/// Тым көп сәтсіз әрекет — жүйе уақытша бұғаттады.
final class BiometricLockedOut extends BiometricResult {
  const BiometricLockedOut();
}

/// Face ID / Touch ID / саусақ ізі. `local_auth` пакетіне жұқа қабат:
/// интерфейс болғандықтан тесттерде жалған нұсқасын береміз.
abstract interface class BiometricService {
  Future<BiometricKind> availableKind();
  Future<BiometricResult> authenticate(String reason);
}

class LocalAuthBiometricService implements BiometricService {
  LocalAuthBiometricService({LocalAuthentication? auth}) : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  /// Құрылғыда қандай биометрия тіркелген (none — жоқ).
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
          biometricOnly: true, // тек Face ID / саусақ ізі (телефон PIN-кодынсыз)
          stickyAuth: true, // қолданба фонға кетіп оралса, тексеру жалғасады
        ),
      );
      return ok ? const BiometricSuccess() : const BiometricFailed();
    } on PlatformException catch (e) {
      // local_auth қате кодтары: NotAvailable, NotEnrolled, LockedOut, PermanentlyLockedOut ...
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
