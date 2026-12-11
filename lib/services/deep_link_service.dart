import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../models/book.dart';
import '../repositories/book_repository.dart';
import '../screens/book_detail_screen.dart';

/// `narxoz://store/product/{id}` сілтемесінен кітаптың id-ін алу.
/// Басқа сілтеме болса — null.
///
///   narxoz://store/product/2      → '2'
///   narxoz://store/product/2/     → '2'
///   narxoz://store/cart           → null
///   https://narxoz.kz/product/2   → null
String? bookIdFromUri(Uri uri) {
  if (uri.scheme.toLowerCase() != 'narxoz' || uri.host.toLowerCase() != 'store') return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length != 2 || segments.first != 'product') return null;
  final id = segments[1].trim();
  return RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id) ? id : null;
}

/// Deep Linking: қолданбадан тыс жерден (Safari, Notes, хабарлама, QR) келген
/// `narxoz://store/product/{id}` сілтемесі сол кітаптың бетін ашады.
///
///   iOS Info.plist (CFBundleURLSchemes: narxoz) ─┐
///   Android intent-filter (scheme narxoz)       ─┼─▶ app_links ─▶ handle(uri)
///                                                │      ├─ қолданба жабық еді: getInitialLink()
///                                                │      └─ қолданба ашық:      uriLinkStream
///   handle ─▶ bookIdFromUri ─▶ кітапты табу (API / SQLite кэш) ─▶ BookDetailScreen
///
/// Face ID құлпы тұрса, сілтеме күтеді: құлып ашылғаннан кейін ғана кітап беті ашылады.
class DeepLinkService {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();

  /// MaterialApp-қа беріледі: сілтеме кез келген экраннан навигация жасай алуы үшін.
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

  /// Кітапты id бойынша табу (тесттерде ауыстырылады).
  Future<Book?> Function(String id) findBook = _findInRepository;

  /// Кітап беті (тесттерде қарапайым экранмен ауыстырылады).
  Widget Function(Book book) detailBuilder = (book) => BookDetailScreen(book: book);

  AppLinks? _appLinks;
  StreamSubscription<Uri>? _subscription;
  bool _locked = false;
  String? _pendingId;
  Uri? _lastUri;
  DateTime? _lastAt;

  /// main()-де runApp-тан кейін бір рет шақырылады.
  Future<void> start({required bool locked}) async {
    _locked = locked;
    final links = _appLinks ??= AppLinks();
    _subscription ??= links.uriLinkStream.listen(
      handle,
      onError: (Object e) => debugPrint('Deep link қатесі: $e'),
    );
    try {
      // Қолданба сілтеме арқылы «суықтан» ашылса — сол сілтеме.
      final initial = await links.getInitialLink();
      if (initial != null) handle(initial);
    } catch (e) {
      debugPrint('Бастапқы сілтемені оқу мүмкін болмады: $e');
    }
  }

  /// Face ID сәтті өткенде шақырылады: күтіп тұрған сілтеме болса — ашамыз.
  void unlock() {
    _locked = false;
    final id = _pendingId;
    _pendingId = null;
    if (id != null) open(id);
  }

  /// Келген сілтемені өңдеу.
  void handle(Uri uri) {
    // Іске қосылғанда бір сілтеме getInitialLink() және stream арқылы екі рет келуі мүмкін.
    final now = DateTime.now();
    if (uri == _lastUri && _lastAt != null && now.difference(_lastAt!) < const Duration(seconds: 2)) {
      return;
    }
    _lastUri = uri;
    _lastAt = now;

    final id = bookIdFromUri(uri);
    if (id == null) {
      _toast('Сілтеме танылмады: $uri');
      return;
    }
    if (_locked) {
      _pendingId = id; // құлып ашылғанша күтеді
      return;
    }
    open(id);
  }

  /// Кітапты тауып, оның бетін ашу.
  Future<void> open(String id, {int attempt = 0}) async {
    // Суық іске қосылуда сілтеме бірінші кадрдан бұрын келуі мүмкін — навигатор дайын болғанша күтеміз.
    if (navigatorKey.currentState == null) {
      if (attempt < 20) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        return open(id, attempt: attempt + 1);
      }
      return;
    }

    final book = await findBook(id);
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;
    if (book == null) {
      _toast('Кітап табылмады (id: $id)');
      return;
    }
    navigator.push(MaterialPageRoute(builder: (_) => detailBuilder(book)));
  }

  void _toast(String text) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  static Future<Book?> _findInRepository(String id) async {
    final repository = BookRepository();
    try {
      final result = await repository.getBooks(); // интернет жоқ болса — SQLite кэштен
      for (final book in result.books) {
        if (book.id == id) return book;
      }
      return null;
    } catch (e) {
      debugPrint('Сілтемедегі кітапты жүктеу мүмкін болмады: $e');
      return null;
    } finally {
      repository.dispose();
    }
  }

  /// Тестте платформасыз құлыпталған күйді беру.
  @visibleForTesting
  void lockForTest() => _locked = true;

  /// Тесттер арасында күйді тазалау.
  @visibleForTesting
  void resetForTest() {
    _locked = false;
    _pendingId = null;
    _lastUri = null;
    _lastAt = null;
    findBook = _findInRepository;
    detailBuilder = (book) => BookDetailScreen(book: book);
  }
}
