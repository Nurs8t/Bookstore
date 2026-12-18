import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kazakh_book_shop/blocs/auth/auth_cubit.dart';
import 'package:kazakh_book_shop/blocs/cart/cart_bloc.dart';
import 'package:kazakh_book_shop/blocs/diary/diary_cubit.dart';
import 'package:kazakh_book_shop/blocs/favorites/favorites_cubit.dart';
import 'package:kazakh_book_shop/blocs/orders/orders_cubit.dart';
import 'package:kazakh_book_shop/providers/avatar_provider.dart';
import 'package:kazakh_book_shop/providers/notes_provider.dart';
import 'package:kazakh_book_shop/providers/settings_provider.dart';
import 'package:kazakh_book_shop/providers/user_provider.dart';
import 'package:kazakh_book_shop/screens/profile_screen.dart';
import 'package:kazakh_book_shop/services/session_store.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
  });

  Widget app({Session? session}) => MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => AuthCubit(restoredSession: session)),
          BlocProvider(create: (_) => CartBloc()),
          BlocProvider(create: (_) => FavoritesCubit()),
          BlocProvider(create: (_) => OrdersCubit()),
          BlocProvider(create: (_) => DiaryCubit()),
        ],
        child: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => SettingsProvider()),
            ChangeNotifierProvider(create: (_) => NotesProvider()),
            ChangeNotifierProvider(create: (_) => UserProvider()),
            ChangeNotifierProvider(create: (_) => AvatarProvider()),
          ],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );

  testWidgets('Кіру беті арқылы кірген қолданушыға «Тіркелу» батырмасы көрінбейді', (tester) async {
    await tester.pumpWidget(app(
      session: Session(
        token: 'test-token-1234567890abcdef',
        email: 'nurs@narxoz.kz',
        username: 'nurs',
        createdAt: DateTime(2026, 12, 18),
      ),
    ));
    await tester.pump();

    expect(find.text('nurs@narxoz.kz'), findsOneWidget);
    expect(find.text('Тіркелу'), findsNothing);
  });

  testWidgets('Қонаққа «Тіркелу» батырмасы көрінеді', (tester) async {
    await tester.pumpWidget(app());
    await tester.pump();

    expect(find.text('Қонақ'), findsOneWidget);
    expect(find.text('Тіркелу'), findsOneWidget);
  });
}
