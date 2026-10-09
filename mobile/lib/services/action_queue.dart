import 'dart:async';
import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../utils/logger.dart';

class QueuedAction {
  final int? id;
  final String actionType;
  final Map<String, dynamic> data;
  final DateTime createdAt;
  final int retryCount;

  QueuedAction({
    this.id,
    required this.actionType,
    required this.data,
    DateTime? createdAt,
    this.retryCount = 0,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
        'action_type': actionType,
        'data': json.encode(data),
        'created_at': createdAt.millisecondsSinceEpoch,
        'retry_count': retryCount,
      };

  factory QueuedAction.fromMap(Map<String, dynamic> map) => QueuedAction(
        id: map['id'] as int?,
        actionType: map['action_type'] as String,
        data: Map<String, dynamic>.from(json.decode(map['data'] as String)),
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
        retryCount: map['retry_count'] as int? ?? 0,
      );
}

class ActionQueue {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    final dir = await getApplicationDocumentsDirectory();
    final path = p.join(dir.path, 'action_queue.db');
    _db = await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        try {
          await db.execute('PRAGMA foreign_keys = ON;');
          await db.execute('PRAGMA journal_mode = WAL;');
          await db.execute('PRAGMA synchronous = NORMAL;');
          await db.execute('PRAGMA cache_size = -32000;');
          await db.execute('PRAGMA temp_store = MEMORY;');
          await db.execute('PRAGMA busy_timeout = 5000;');
          await db.execute('PRAGMA auto_vacuum = INCREMENTAL;');
        } catch (e) {
          appLogger.e('ActionQueue: failed to configure PRAGMAs: $e');
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
CREATE TABLE action_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  action_type TEXT NOT NULL,
  data TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  retry_count INTEGER DEFAULT 0
)
''');
        await db.execute('''
CREATE INDEX IF NOT EXISTS idx_action_queue_created 
ON action_queue (created_at ASC)
''');
      },
    );
    return _db!;
  }

  static Future<void> enqueue(String actionType, Map<String, dynamic> data) async {
    try {
      final db = await database;
      await db.insert('action_queue', QueuedAction(actionType: actionType, data: data).toMap());
      appLogger.i('Action queued: $actionType');
    } catch (e) {
      appLogger.e('Failed to enqueue action: $e');
    }
  }

  /// Bulk atomic enqueue of multiple actions
  static Future<void> enqueueAll(List<QueuedAction> actions) async {
    if (actions.isEmpty) return;
    try {
      final db = await database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final action in actions) {
          batch.insert('action_queue', action.toMap());
        }
        await batch.commit(noResult: true);
      });
      appLogger.i('Batched ${actions.length} actions in queue');
    } catch (e) {
      appLogger.e('Failed to enqueue actions batch: $e');
    }
  }

  static Future<List<QueuedAction>> peekAll() async {
    try {
      final db = await database;
      final rows = await db.query(
        'action_queue',
        columns: const ['id', 'action_type', 'data', 'created_at', 'retry_count'],
        orderBy: 'created_at ASC',
      );
      return rows.map((r) => QueuedAction.fromMap(r)).toList();
    } catch (e) {
      appLogger.e('Failed to peek actions: $e');
      return [];
    }
  }

  static Future<void> remove(int id) async {
    try {
      final db = await database;
      await db.delete('action_queue', where: 'id = ?', whereArgs: [id]);
    } catch (e) {
      appLogger.e('Failed to remove action: $e');
    }
  }

  /// Bulk atomic removal of multiple actions
  static Future<void> removeMultiple(List<int> ids) async {
    if (ids.isEmpty) return;
    try {
      final db = await database;
      await db.transaction((txn) async {
        final batch = txn.batch();
        for (final id in ids) {
          batch.delete('action_queue', where: 'id = ?', whereArgs: [id]);
        }
        await batch.commit(noResult: true);
      });
    } catch (e) {
      appLogger.e('Failed to remove multiple actions: $e');
    }
  }

  static Future<void> incrementRetry(int id) async {
    try {
      final db = await database;
      await db.rawUpdate(
        'UPDATE action_queue SET retry_count = retry_count + 1 WHERE id = ?',
        [id],
      );
    } catch (e) {
      appLogger.e('Failed to increment retry: $e');
    }
  }

  static Future<int> count() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) as c FROM action_queue');
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      appLogger.e('Failed to count actions: $e');
      return 0;
    }
  }

  static Future<void> clear() async {
    try {
      final db = await database;
      await db.delete('action_queue');
    } catch (e) {
      appLogger.e('Failed to clear queue: $e');
    }
  }

  /// Process the queue — calls [processor] for each action.
  /// Removes actions that succeed, increments retry for failures.
  /// Actions with retry_count >= [maxRetries] are removed with a warning.
  static Future<void> processAll({
    required Future<bool> Function(QueuedAction action) processor,
    int maxRetries = 5,
  }) async {
    final actions = await peekAll();
    for (final action in actions) {
      try {
        final success = await processor(action);
        if (success) {
          await remove(action.id!);
          appLogger.i('Action processed: ${action.actionType}');
        } else {
          await incrementRetry(action.id!);
          if (action.retryCount >= maxRetries) {
            appLogger.w('Action dropped after $maxRetries retries: ${action.actionType}');
            await remove(action.id!);
          }
        }
      } catch (e) {
        appLogger.e('Error processing action ${action.id}: $e');
        await incrementRetry(action.id!);
      }
    }
  }
}
