import 'package:flutter/foundation.dart';

import '../models/book.dart';
import '../services/book_api_service.dart';
import '../services/database_helper.dart';

class BooksResult {
  final List<Book> books;

  final bool fromCache;

  final DateTime? cachedAt;

  final String? errorMessage;

  const BooksResult({
    required this.books,
    this.fromCache = false,
    this.cachedAt,
    this.errorMessage,
  });
}

class BookRepository {
  BookRepository({BookApiService? api, DatabaseHelper? db})
      : _api = api ?? BookApiService(),
        _db = db ?? DatabaseHelper.instance;

  final BookApiService _api;
  final DatabaseHelper _db;

  Future<BooksResult> getBooks() async {
    try {
      final books = await _api.fetchBooks();
      await _saveToCache(books);
      return BooksResult(books: books);
    } on ApiException catch (e) {
      final cached = await _readCache();
      if (cached.isEmpty) rethrow;
      return BooksResult(
        books: cached,
        fromCache: true,
        cachedAt: await _safe(_db.lastCacheTime, null),
        errorMessage: e.message,
      );
    }
  }

  Future<void> _saveToCache(List<Book> books) async {
    try {
      await _db.replaceBooksCache(books);
    } catch (e) {
      debugPrint('Кэшке жазу мүмкін болмады: $e');
    }
  }

  Future<List<Book>> _readCache() => _safe(_db.getCachedBooks, const <Book>[]);

  Future<T> _safe<T>(Future<T> Function() action, T fallback) async {
    try {
      return await action();
    } catch (e) {
      debugPrint('Кэшті оқу мүмкін болмады: $e');
      return fallback;
    }
  }

  void dispose() => _api.dispose();
}
