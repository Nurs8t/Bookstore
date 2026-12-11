import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_cubit.dart';
import '../services/biometric_service.dart';
import '../services/deep_link_service.dart';
import '../utils/app_theme.dart';
import 'login_screen.dart';
import 'root_screen.dart';

/// Құлып экраны: сақталған сессия бар, бірақ баптауларда Face ID қорғауы қосулы.
///
///   main() ──сессия бар + biometricLock──▶ LockScreen ──Face ID сәтті──▶ RootScreen
///                                              └──«Басқа аккаунт»──▶ logout → LoginScreen
///
/// Сессия токені Keychain/KeyStore-да тұр (Secure Vault); Face ID — оған қосымша қабат:
/// телефонды біреу алса да, қолданбаны аша алмайды.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, this.biometrics, this.next});

  /// Тесттерде жалған сервис беру үшін.
  final BiometricService? biometrics;

  /// Құлып ашылған соң көрсетілетін экран (әдепкі — RootScreen).
  final WidgetBuilder? next;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  late final BiometricService _biometrics = widget.biometrics ?? LocalAuthBiometricService();

  BiometricKind _kind = BiometricKind.faceId;
  bool _checking = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    // Экран сызылған соң бірден Face ID терезесін ашамыз.
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _message = null;
    });

    final kind = await _biometrics.availableKind();
    if (!mounted) return;
    setState(() => _kind = kind);

    if (kind == BiometricKind.none) {
      setState(() {
        _checking = false;
        _message = 'Құрылғыда Face ID / саусақ ізі бапталмаған. Құпиясөзбен кіріңіз.';
      });
      return;
    }

    final result = await _biometrics.authenticate('Кітап дүкеніне кіру үшін тұлғаңызды растаңыз');
    if (!mounted) return;

    switch (result) {
      case BiometricSuccess():
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: widget.next ?? (_) => const RootScreen()),
        );
        // Құлып тұрғанда келген сілтеме болса — енді ашамыз.
        DeepLinkService.instance.unlock();
        return;
      case BiometricFailed():
        _message = 'Расталмады. Қайталап көріңіз.';
      case BiometricLockedOut():
        _message = 'Тым көп сәтсіз әрекет. Біраз күтіңіз немесе құпиясөзбен кіріңіз.';
      case BiometricUnavailable(:final message):
        _message = message;
    }
    setState(() => _checking = false);
  }

  /// Face ID-сіз кіру: сессияны жауып, кіру экранына (email + құпиясөз).
  Future<void> _usePassword() async {
    await context.read<AuthCubit>().logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final name = auth is AuthSuccess ? auth.username : '';
    final icon = _kind == BiometricKind.fingerprint ? Icons.fingerprint : Icons.face_retouching_natural;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.lock_outline, size: 40, color: context.accent),
                  const SizedBox(height: 12),
                  const Text(
                    'Қолданба құлыпталған',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  if (name.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      name,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  ],
                  const SizedBox(height: 32),
                  // Үлкен батырма: басса — Face ID терезесі қайта ашылады.
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: _checking
                        ? const Padding(
                            padding: EdgeInsets.all(34),
                            child: CircularProgressIndicator(),
                          )
                        : IconButton.filledTonal(
                            tooltip: '${_kind.label} арқылы ашу',
                            iconSize: 56,
                            onPressed: _unlock,
                            icon: Icon(icon),
                          ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _checking ? 'Тексерілуде…' : '${_kind.label} арқылы ашу',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.red.shade700),
                    ),
                  ],
                  const SizedBox(height: 32),
                  TextButton.icon(
                    onPressed: _checking ? null : _usePassword,
                    icon: const Icon(Icons.password),
                    label: const Text('Құпиясөзбен / басқа аккаунтпен кіру'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
