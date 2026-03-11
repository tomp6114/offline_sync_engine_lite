import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:offline_sync_engine_lite/src/interfaces/mutation_queue_service.dart';
import 'package:offline_sync_engine_lite/src/models/sync_mutation.dart';

/// A persistent implementation of [MutationQueueService] utilizing SQLite.
/// 
/// This queue ensures that mutations survive app unloads and device restarts,
/// making it ideal for robust offline-first applications.
class SqfliteMutationQueue implements MutationQueueService {
  static const String _tableName = 'mutation_queue';
  final String dbName;
  Database? _db;

  SqfliteMutationQueue({this.dbName = 'offline_sync_engine.db'});

  /// Initializes the SQLite database and creates the underlying table.
  Future<void> init() async {
    if (_db != null) return;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, dbName);

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_tableName (
            mutationId TEXT PRIMARY KEY,
            type TEXT NOT NULL,
            entityId TEXT NOT NULL,
            payload TEXT,
            timestamp INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  /// Ensures database is initialized before any operation.
  Future<Database> get _database async {
    if (_db == null) await init();
    return _db!;
  }

  @override
  Future<void> enqueue(SyncMutation<dynamic> mutation) async {
    final db = await _database;
    await db.insert(
      _tableName,
      {
        'mutationId': mutation.mutationId,
        'type': mutation.type.name,
        'entityId': mutation.entityId,
        // Convert dynamic payload payload to JSON string if it exists
        'payload': mutation.payload != null ? jsonEncode(mutation.payload) : null,
        'timestamp': mutation.timestamp.millisecondsSinceEpoch,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<SyncMutation<dynamic>?> peek() async {
    final db = await _database;
    final maps = await db.query(
      _tableName,
      orderBy: 'timestamp ASC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return _fromMap(maps.first);
  }

  @override
  Future<List<SyncMutation<dynamic>>> getAll() async {
    final db = await _database;
    final maps = await db.query(
      _tableName,
      orderBy: 'timestamp ASC',
    );

    return maps.map(_fromMap).toList();
  }

  @override
  Future<void> remove(String mutationId) async {
    final db = await _database;
    await db.delete(
      _tableName,
      where: 'mutationId = ?',
      whereArgs: [mutationId],
    );
  }

  @override
  Future<void> clear() async {
    final db = await _database;
    await db.delete(_tableName);
  }

  /// Transforms an SQLite map row back into a [SyncMutation] object.
  SyncMutation<dynamic> _fromMap(Map<String, dynamic> map) {
    return SyncMutation<dynamic>(
      mutationId: map['mutationId'] as String,
      type: MutationType.values.byName(map['type'] as String),
      entityId: map['entityId'] as String,
      payload: map['payload'] != null ? jsonDecode(map['payload'] as String) : null,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
    );
  }
}
