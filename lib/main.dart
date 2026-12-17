import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'blocs/auth/auth_cubit.dart';
import 'blocs/cart/cart_bloc.dart';
import 'blocs/diary/diary_cubit.dart';
import 'blocs/favorites/favorites_cubit.dart';
import 'blocs/orders/orders_cubit.dart';
import 'providers/notes_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/avatar_provider.dart';
import 'providers/user_provider.dart';
import 'screens/lock_screen.dart';
import 'screens/onboarding_screen.dart';
import 'firebase_options.dart';
import 'services/deep_link_service.dart';
import 'services/firebase_auth_gateway.dart';
import 'services/remote_auth.dart';
import 'screens/login_screen.dart';
import 'screens/root_screen.dart';
import 'services/session_store.dart';
import 'utils/app_theme.dart';

/// Қолданба іске қосылмас БҰРЫН сақталған баптауларды оқимыз:
///   1. ensureInitialized() — runApp()-тан бұрын плагиндерді (shared_preferences)
///      шақыру үшін Flutter-дің нативті байланысын іске қосады.
///   2. SharedPreferences.getInstance() — дисктегі мәндерді жадқа жүктейді.
///   3. Keychain/KeyStore-дан сессия токенін оқимыз — бар болса, кіру экранын өткізіп жібереміз.
///   4. Сессия бар және Face ID қорғауы қосулы болса — алдымен құлып экраны.
///   5. runApp() — бірінші кадрдан бастап дұрыс тақырып пен дұрыс экран.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (e) {
    debugPrint('Баптауларды оқу мүмкін болмады: $e');
  }

  Session? session;
  try {
    session = await SessionStore().read();
  } catch (e) {
    debugPrint('Сессияны оқу мүмкін болмады: $e');
  }

  // Firebase Auth: бапталған болса — аккаунттар бұлтта; әйтпесе тек осы құрылғыда (Keychain).
  RemoteAuth? remoteAuth;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 8));
    remoteAuth = FirebaseAuthGateway();
  } catch (e) {
    debugPrint('Firebase қосылмады, жергілікті режим: $e');
  }

  final settings = SettingsProvider(prefs);
  runApp(BookShopApp(
    settings: settings,
    notes: NotesProvider(prefs),
    session: session,
    remoteAuth: remoteAuth,
    // Тек іске қосылған сәттегі мән: баптауларда қосқышты басқанда
    // ашық тұрған экран кенет құлыпталып қалмауы үшін.
    lockOnStart: session != null && settings.biometricLock,
    // Алғаш ашылғанда — таныстыру экрандары (бір рет).
    showOnboarding: session == null && !(prefs?.getBool(OnboardingScreen.prefsKey) ?? false),
  ));

  // Deep Linking: narxoz://store/product/{id} → кітап беті.
  // Face ID құлпы тұрса, сілтеме құлып ашылғанша күтеді.
  unawaited(DeepLinkService.instance.start(locked: session != null && settings.biometricLock));
}

class BookShopApp extends StatelessWidget {
  const BookShopApp({
    super.key,
    this.settings,
    this.notes,
    this.session,
    this.remoteAuth,
    this.lockOnStart = false,
    this.showOnboarding = false,
  });

  /// main() ішінде алдын ала жүктелген баптаулар мен жазбалар.
  /// null болса (виджет тесті) — бос, жадтағы нұсқалар жасалады.
  final SettingsProvider? settings;
  final NotesProvider? notes;

  /// Шифрланған қоймадан оқылған сессия (null — кірмеген).
  final Session? session;

  /// Firebase Auth (null — Firebase бапталмаған, аккаунттар тек осы құрылғыда).
  final RemoteAuth? remoteAuth;

  /// true — бірінші экран Face ID құлпы (LockScreen).
  final bool lockOnStart;

  /// true — бірінші экран таныстыру (OnboardingScreen), содан кейін кіру.
  final bool showOnboarding;

  @override
  Widget build(BuildContext context) {
    // BLoC: кіру, себет, таңдаулылар, тапсырыстар (каталог — CatalogScreen ішінде).
    // Provider: қолданушы профилі, баптаулар, жазбалар (shared_preferences).
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(restoredSession: session, remote: remoteAuth)),
        // Себет іске қосылғанда SQLite-тан жүктеледі (LoadCartEvent).
        BlocProvider(create: (_) => CartBloc()..add(const LoadCartEvent())),
        // Таңдаулылар мен тапсырыстар — SQLite-тан жүктелетін Cubit-тер.
        BlocProvider(create: (_) => FavoritesCubit()..load()),
        BlocProvider(create: (_) => OrdersCubit()..load()),
        // Оқырман күнделігі: суреттер + GPS координаттары (SQLite).
        BlocProvider(create: (_) => DiaryCubit()..load()),
      ],
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => settings ?? SettingsProvider()),
          ChangeNotifierProvider(create: (_) => notes ?? NotesProvider()),
          // Қолданушы профилі — shared_preferences.
          ChangeNotifierProvider(create: (_) => UserProvider()..load()),
          // Профиль суреті (камера / галерея)
          ChangeNotifierProvider(create: (_) => AvatarProvider()..load()),
        ],
        child: Consumer<SettingsProvider>(
          builder: (context, settings, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            navigatorKey: DeepLinkService.navigatorKey,
            scaffoldMessengerKey: DeepLinkService.messengerKey,
            title: 'Қазақ әдебиеті дүкені',
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            scrollBehavior: const AppScrollBehavior(),
            // Баптаулардағы қаріп өлшемі жүйенікіне көбейтіледі (жоғарғы шегі ×1.6).
            builder: (context, child) {
              final media = MediaQuery.of(context);
              final scale = (media.textScaler.scale(1) * settings.textSize.factor).clamp(0.8, 1.6);
              return MediaQuery(
                data: media.copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              );
            },
            home: session != null
                ? (lockOnStart ? const LockScreen() : const RootScreen())
                : showOnboarding
                    ? OnboardingScreen(next: (_) => const LoginScreen())
                    : const LoginScreen(),
          ),
        ),
      ),
    );
  }
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}
