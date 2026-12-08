import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/receipt.dart';

class ReceiptDatabase {
  ReceiptDatabase._();
  static final ReceiptDatabase instance = ReceiptDatabase._();

  Future<Database>? _databaseFuture;

  Future<Database> get database => _databaseFuture ??= _open();

  Future<Database> _open() async {
    final dbPath = path.join(await getDatabasesPath(), 'receipt_history.db');
    return openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE receipts (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            created_at TEXT NOT NULL,
            type TEXT NOT NULL,
            details_json TEXT NOT NULL,
            total REAL NOT NULL
          )
        ''');
        await db.execute(
          'CREATE INDEX receipts_created_at_idx ON receipts(created_at)',
        );
      },
    );
  }

  Future<int> insert(ReceiptRecord receipt) async {
    final db = await database;
    return db.insert('receipts', receipt.toMap());
  }

  Future<List<ReceiptRecord>> search(String query) async {
    final db = await database;
    final normalized = query.trim();
    final typeMatches = ReceiptType.values
        .where((type) => type.label.toLowerCase().contains(normalized.toLowerCase()))
        .map((type) => type.name)
        .toList();
    final clauses = <String>[
      'type LIKE ?',
      'details_json LIKE ?',
      'created_at LIKE ?',
      'CAST(total AS TEXT) LIKE ?',
    ];
    final args = <Object?>[
      ...List.filled(4, '%$normalized%'),
    ];
    if (typeMatches.isNotEmpty) {
      clauses.add('type IN (${List.filled(typeMatches.length, '?').join(', ')})');
      args.addAll(typeMatches);
    }
    final rows = await db.query(
      'receipts',
      where: normalized.isEmpty ? null : clauses.join(' OR '),
      whereArgs: normalized.isEmpty ? null : args,
      orderBy: 'created_at DESC, id DESC',
    );
    return rows
        .map((row) => ReceiptRecord.fromMap(Map<String, dynamic>.from(row)))
        .toList(growable: false);
  }

  Future<ReceiptRecord?> getById(int id) async {
    final db = await database;
    final rows = await db.query('receipts', where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty
        ? null
        : ReceiptRecord.fromMap(Map<String, dynamic>.from(rows.first));
  }
}
