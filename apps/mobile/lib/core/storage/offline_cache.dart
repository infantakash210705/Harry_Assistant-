// lib/core/storage/offline_cache.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:convert';

class OfflineCache {
  static Database? _db;

  static Future<Database> get db async {
    _db ??= await _initDb();
    return _db!;
  }

  static Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'harry_cache.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT NOT NULL,
            role TEXT NOT NULL,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL,
            synced INTEGER DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            data TEXT NOT NULL,
            synced INTEGER DEFAULT 1,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE pending_messages (
            id TEXT PRIMARY KEY,
            conversation_id TEXT,
            content TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE kv_store (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('CREATE INDEX idx_messages_conv ON messages(conversation_id)');
        await db.execute('CREATE INDEX idx_tasks_updated ON tasks(updated_at)');
      },
    );
  }

  // ── Messages ─────────────────────────────────────────────────────────────
  static Future<void> saveMessage(Map<String, dynamic> message) async {
    final database = await db;
    await database.insert('messages', {
      'id': message['id'] ?? _tempId(),
      'conversation_id': message['conversation_id'],
      'role': message['role'],
      'content': message['content'],
      'created_at': message['created_at'] ?? DateTime.now().toIso8601String(),
      'synced': 1,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, dynamic>>> getMessages(String conversationId, {int limit = 30}) async {
    final database = await db;
    final results = await database.query('messages',
        where: 'conversation_id = ?', whereArgs: [conversationId],
        orderBy: 'created_at DESC', limit: limit);
    return results.reversed.toList();
  }

  // ── Pending (offline) messages ────────────────────────────────────────────
  static Future<void> queuePendingMessage(String content, String? conversationId) async {
    final database = await db;
    await database.insert('pending_messages', {
      'id': _tempId(),
      'conversation_id': conversationId,
      'content': content,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  static Future<List<Map<String, dynamic>>> getPendingMessages() async {
    final database = await db;
    return database.query('pending_messages', orderBy: 'created_at ASC');
  }

  static Future<void> clearPendingMessage(String id) async {
    final database = await db;
    await database.delete('pending_messages', where: 'id = ?', whereArgs: [id]);
  }

  // ── Tasks ─────────────────────────────────────────────────────────────────
  static Future<void> cacheTask(Map<String, dynamic> task) async {
    final database = await db;
    await database.insert('tasks', {
      'id': task['id'],
      'data': jsonEncode(task),
      'synced': 1,
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, dynamic>>> getCachedTasks() async {
    final database = await db;
    final rows = await database.query('tasks', orderBy: 'updated_at DESC');
    return rows.map((r) => jsonDecode(r['data'] as String) as Map<String, dynamic>).toList();
  }

  // ── Key-Value store ──────────────────────────────────────────────────────
  static Future<void> set(String key, dynamic value) async {
    final database = await db;
    await database.insert('kv_store', {
      'key': key, 'value': jsonEncode(value),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<T?> get<T>(String key) async {
    final database = await db;
    final rows = await database.query('kv_store', where: 'key = ?', whereArgs: [key], limit: 1);
    if (rows.isEmpty) return null;
    return jsonDecode(rows.first['value'] as String) as T?;
  }

  static Future<void> delete(String key) async {
    final database = await db;
    await database.delete('kv_store', where: 'key = ?', whereArgs: [key]);
  }

  // ── Utility ──────────────────────────────────────────────────────────────
  static String _tempId() => 'tmp_${DateTime.now().millisecondsSinceEpoch}';

  static Future<void> clear() async {
    final database = await db;
    await database.delete('messages');
    await database.delete('tasks');
    await database.delete('pending_messages');
    await database.delete('kv_store');
  }
}