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
import 'services/cloud_store.dart';
import 'services/deep_link_service.dart';
import 'services/firebase_auth_gateway.dart';
import 'services/remote_auth.dart';
import 'screens/login_screen.dart';
import 'screens/root_screen.dart';
import 'services/session_store.dart';
import 'utils/app_theme.dart';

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

  RemoteAuth? remoteAuth;
  CloudStore? cloudStore;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
        .timeout(const Duration(seconds: 8));
    cloudStore = FirestoreCloudStore();
    remoteAuth = FirebaseAuthGateway(cloud: cloudStore);
  } catch (e) {
    debugPrint('Firebase қосылмады, жергілікті режим: $e');
  }

  final settings = SettingsProvider(prefs);
  runApp(BookShopApp(
    settings: settings,
    notes: NotesProvider(prefs),
    session: session,
    remoteAuth: remoteAuth,
    cloudStore: cloudStore,
    lockOnStart: session != null && settings.biometricLock,
    showOnboarding: session == null && !(prefs?.getBool(OnboardingScreen.prefsKey) ?? false),
  ));

  unawaited(DeepLinkService.instance.start(locked: session != null && settings.biometricLock));
}

class BookShopApp extends StatelessWidget {
  const BookShopApp({
    super.key,
    this.settings,
    this.notes,
    this.session,
    this.remoteAuth,
    this.cloudStore,
    this.lockOnStart = false,
    this.showOnboarding = false,
  });

  final SettingsProvider? settings;
  final NotesProvider? notes;

  final Session? session;

  final RemoteAuth? remoteAuth;

  final CloudStore? cloudStore;

  final bool lockOnStart;

  final bool showOnboarding;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit(restoredSession: session, remote: remoteAuth)),
        BlocProvider(create: (_) => CartBloc()..add(const LoadCartEvent())),
        BlocProvider(create: (_) => FavoritesCubit()..load()),
        BlocProvider(create: (_) => OrdersCubit(cloud: cloudStore)..load()),
        BlocProvider(create: (_) => DiaryCubit()..load()),
      ],
      child: MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => settings ?? SettingsProvider()),
          ChangeNotifierProvider(create: (_) => notes ?? NotesProvider()),
          ChangeNotifierProvider(create: (_) => UserProvider()..load()),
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
