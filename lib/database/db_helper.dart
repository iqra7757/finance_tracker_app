import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../models/transaction_model.dart';

class DBHelper {
  DBHelper._privateConstructor();
  static final DBHelper instance = DBHelper._privateConstructor();

  static const String _webStorageKey = 'finance_tracker_web_transactions_v1';
  static Database? _database;

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'finance_tracker.db');

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        note TEXT
      )
    ''');
  }

  // Web: SharedPreferences se data read karein
  Future<List<TransactionModel>> _readWebTransactions() async {
    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_webStorageKey);
    if (rawJson == null || rawJson.isEmpty) return [];

    final decoded = jsonDecode(rawJson) as List<dynamic>;
    return decoded
        .map(
          (item) => TransactionModel.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  }

  // Web: SharedPreferences mein data save karein
  Future<void> _writeWebTransactions(List<TransactionModel> items) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(items.map((e) => e.toMap()).toList());
    await prefs.setString(_webStorageKey, encoded);
  }

  List<TransactionModel> _sortTransactions(List<TransactionModel> list) {
    final sorted = List<TransactionModel>.from(list);
    sorted.sort((a, b) {
      final dateCompare = b.date.compareTo(a.date);
      if (dateCompare != 0) return dateCompare;
      return (b.id ?? 0).compareTo(a.id ?? 0);
    });
    return sorted;
  }

  Future<int> insertTransaction(TransactionModel txn) async {
    if (kIsWeb) {
      final current = await _readWebTransactions();
      final maxId = current.fold<int>(
        0,
        (max, item) => (item.id ?? 0) > max ? (item.id ?? 0) : max,
      );
      final assignedId = txn.id ?? (maxId + 1);

      final map = txn.toMap();
      map['id'] = assignedId;
      final newTxn = TransactionModel.fromMap(map);

      current.removeWhere((item) => item.id == assignedId);
      current.add(newTxn);
      await _writeWebTransactions(current);
      return assignedId;
    }

    final db = await database;
    if (db == null) return -1;
    return await db.insert('transactions', txn.toMap());
  }

  Future<List<TransactionModel>> getTransactions() async {
    if (kIsWeb) {
      final list = await _readWebTransactions();
      return _sortTransactions(list);
    }

    final db = await database;
    if (db == null) return [];
    final maps = await db.query('transactions', orderBy: 'date DESC, id DESC');
    return maps.map((e) => TransactionModel.fromMap(e)).toList();
  }

  Future<int> updateTransaction(TransactionModel txn) async {
    if (kIsWeb) {
      if (txn.id == null) return 0;
      final current = await _readWebTransactions();
      final index = current.indexWhere((item) => item.id == txn.id);
      if (index == -1) return 0;
      current[index] = txn;
      await _writeWebTransactions(current);
      return 1;
    }

    final db = await database;
    if (db == null) return 0;
    return await db.update(
      'transactions',
      txn.toMap(),
      where: 'id = ?',
      whereArgs: [txn.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    if (kIsWeb) {
      final current = await _readWebTransactions();
      final beforeLength = current.length;
      current.removeWhere((item) => item.id == id);
      if (current.length != beforeLength) {
        await _writeWebTransactions(current);
      }
      return beforeLength - current.length;
    }

    final db = await database;
    if (db == null) return 0;
    return await db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }
}