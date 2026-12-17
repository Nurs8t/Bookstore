import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../models/cart_item.dart';
import '../models/diary_entry.dart';
import '../models/order.dart';

class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'bookstore.db';
  static const int _dbVersion = 4;

  static const String tableCart = 'cart_items';
  static const String tableFavorites = 'favorites';
  static const String tableOrders = 'orders';
  static const String tableCache = 'products_cache';
  static const String tableDiary = 'diary_entries';

  static const String _createDiarySql = '''
    CREATE TABLE IF NOT EXISTS $tableDiary (
      id          INTEGER PRIMARY KEY AUTOINCREMENT,
      photo_file  TEXT    NOT NULL,
      caption     TEXT    NOT NULL,
      book_title  TEXT,
      latitude    REAL,
      longitude   REAL,
      accuracy    REAL,
      altitude    REAL,
      located_at  INTEGER,
      address     TEXT,
      created_at  INTEGER NOT NULL
    )
  ''';

  Future<Database>? _dbFuture;

  @visibleForTesting
  String? databasePathOverride;

  Future<Database> get database => _dbFuture ??= _open();

  Future<Database> _open() async {
    final path = databasePathOverride ?? join(await getDatabasesPath(), _dbName);
    debugPrint('SQLite: $path');

    return openDatabase(
      path,
      version: _dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE $tableCart (
        book_id    TEXT PRIMARY KEY,
        book_json  TEXT    NOT NULL,
        quantity   INTEGER NOT NULL DEFAULT 1,
        updated_at INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableFavorites (
        book_id   TEXT PRIMARY KEY,
        book_json TEXT    NOT NULL,
        added_at  INTEGER NOT NULL
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableOrders (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        created_at INTEGER NOT NULL,
        total      INTEGER NOT NULL,
        item_count INTEGER NOT NULL,
        items_json TEXT    NOT NULL,
        delivery_json TEXT,
        delivery_fee  INTEGER NOT NULL DEFAULT 0
      )
    ''');

    batch.execute('''
      CREATE TABLE $tableCache (
        book_id   TEXT PRIMARY KEY,
        book_json TEXT    NOT NULL,
        position  INTEGER NOT NULL,
        cached_at INTEGER NOT NULL
      )
    ''');

    batch.execute(_createDiarySql);

    await batch.commit(noResult: true);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE $tableOrders ADD COLUMN delivery_json TEXT');
      await db.execute(
          'ALTER TABLE $tableOrders ADD COLUMN delivery_fee INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute(_createDiarySql);
    } else if (oldVersion < 4) {
      await db.execute('ALTER TABLE $tableDiary ADD COLUMN address TEXT');
    }
  }

  static int get _now => DateTime.now().millisecondsSinceEpoch;

  Future<List<CartItem>> getCartItems() async {
    final db = await database;
    final rows = await db.query(tableCart, orderBy: 'updated_at ASC');
    return rows
        .map((r) => CartItem(
              book: Book.fromMap(jsonDecode(r['book_json'] as String)),
              quantity: r['quantity'] as int,
            ))
        .toList();
  }

  Future<void> upsertCartItem(Book book, int quantity) async {
    final db = await database;
    await db.insert(
      tableCart,
      {
        'book_id': book.id,
        'book_json': jsonEncode(book.toMap()),
        'quantity': quantity,
        'updated_at': _now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> updateCartQuantity(String bookId, int quantity) async {
    final db = await database;
    return db.update(
      tableCart,
      {'quantity': quantity},
      where: 'book_id = ?',
      whereArgs: [bookId],
    );
  }

  Future<int> deleteCartItem(String bookId) async {
    final db = await database;
    return db.delete(tableCart, where: 'book_id = ?', whereArgs: [bookId]);
  }

  Future<int> clearCart() async {
    final db = await database;
    return db.delete(tableCart);
  }

  Future<List<Book>> getFavorites() async {
    final db = await database;
    final rows = await db.query(tableFavorites, orderBy: 'added_at ASC');
    return rows.map((r) => Book.fromMap(jsonDecode(r['book_json'] as String))).toList();
  }

  Future<void> insertFavorite(Book book) async {
    final db = await database;
    await db.insert(
      tableFavorites,
      {'book_id': book.id, 'book_json': jsonEncode(book.toMap()), 'added_at': _now},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  Future<int> deleteFavorite(String bookId) async {
    final db = await database;
    return db.delete(tableFavorites, where: 'book_id = ?', whereArgs: [bookId]);
  }

  Future<int> insertOrder(OrderRecord order) async {
    final db = await database;
    return db.insert(tableOrders, order.toRow());
  }

  Future<List<OrderRecord>> getOrders() async {
    final db = await database;
    final rows = await db.query(tableOrders, orderBy: 'created_at DESC');
    return rows.map(OrderRecord.fromRow).toList();
  }

  Future<int> deleteOrder(int id) async {
    final db = await database;
    return db.delete(tableOrders, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> clearOrders() async {
    final db = await database;
    return db.delete(tableOrders);
  }

  Future<int> insertDiaryEntry(DiaryEntry entry) async {
    final db = await database;
    return db.insert(tableDiary, entry.toRow());
  }

  Future<List<DiaryEntry>> getDiaryEntries() async {
    final db = await database;
    final rows = await db.query(tableDiary, orderBy: 'created_at DESC, id DESC');
    return rows.map(DiaryEntry.fromRow).toList();
  }

  Future<int> deleteDiaryEntry(int id) async {
    final db = await database;
    return db.delete(tableDiary, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> replaceBooksCache(List<Book> books) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(tableCache);
      final batch = txn.batch();
      for (var i = 0; i < books.length; i++) {
        batch.insert(tableCache, {
          'book_id': books[i].id,
          'book_json': jsonEncode(books[i].toMap()),
          'position': i,
          'cached_at': _now,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> clearBooksCache() async {
    final db = await database;
    return db.delete(tableCache);
  }

  Future<List<Book>> getCachedBooks() async {
    final db = await database;
    final rows = await db.query(tableCache, orderBy: 'position ASC');
    return rows.map((r) => Book.fromMap(jsonDecode(r['book_json'] as String))).toList();
  }

  Future<DateTime?> lastCacheTime() async {
    final db = await database;
    final rows = await db.rawQuery('SELECT MAX(cached_at) AS t FROM $tableCache');
    final millis = Sqflite.firstIntValue(rows);
    return millis == null ? null : DateTime.fromMillisecondsSinceEpoch(millis);
  }

  Future<Map<String, int>> tableCounts() async {
    final db = await database;
    final result = <String, int>{};
    for (final table in [tableCart, tableFavorites, tableOrders, tableCache, tableDiary]) {
      final rows = await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
      result[table] = Sqflite.firstIntValue(rows) ?? 0;
    }
    return result;
  }

  Future<void> close() async {
    final future = _dbFuture;
    _dbFuture = null;
    if (future != null) await (await future).close();
  }

  @visibleForTesting
  Future<void> deleteDatabaseFile() async {
    await close();
    if (databasePathOverride == null) {
      await deleteDatabase(join(await getDatabasesPath(), _dbName));
    }
  }
}
