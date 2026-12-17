import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';

import '../models/book.dart';
import '../repositories/book_repository.dart';
import '../screens/book_detail_screen.dart';

String? bookIdFromUri(Uri uri) {
  if (uri.scheme.toLowerCase() != 'narxoz' || uri.host.toLowerCase() != 'store') return null;
  final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length != 2 || segments.first != 'product') return null;
  final id = segments[1].trim();
  return RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id) ? id : null;
}

class DeepLinkService {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
  static final GlobalKey<ScaffoldMessengerState> messengerKey = GlobalKey<ScaffoldMessengerState>();

  Future<Book?> Function(String id) findBook = _findInRepository;

  Widget Function(Book book) detailBuilder = (book) => BookDetailScreen(book: book);

  AppLinks? _appLinks;
  StreamSubscription<Uri>? _subscription;
  bool _locked = false;
  String? _pendingId;
  Uri? _lastUri;
  DateTime? _lastAt;

  Future<void> start({required bool locked}) async {
    _locked = locked;
    final links = _appLinks ??= AppLinks();
    _subscription ??= links.uriLinkStream.listen(
      handle,
      onError: (Object e) => debugPrint('Deep link қатесі: $e'),
    );
    try {
      final initial = await links.getInitialLink();
      if (initial != null) handle(initial);
    } catch (e) {
      debugPrint('Бастапқы сілтемені оқу мүмкін болмады: $e');
    }
  }

  void unlock() {
    _locked = false;
    final id = _pendingId;
    _pendingId = null;
    if (id != null) open(id);
  }

  void handle(Uri uri) {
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
      _pendingId = id;
      return;
    }
    open(id);
  }

  Future<void> open(String id, {int attempt = 0}) async {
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
      final result = await repository.getBooks();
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

  @visibleForTesting
  void lockForTest() => _locked = true;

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
