import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:wavvy_music/services/database_helper.dart';

class MockDatabase implements Database {
  final List<String> executedStatements = [];

  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    executedStatements.add(sql);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  group('DatabaseHelper - Batch 1 Engine PRAGMAs & WAL Mode Tests', () {
    late DatabaseHelper dbHelper;
    late MockDatabase mockDb;

    setUp(() {
      dbHelper = DatabaseHelper.instance;
      mockDb = MockDatabase();
      DatabaseHelper.resetForTesting();
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('onConfigure executes all required performance and safety PRAGMAs', () async {
      await dbHelper.onConfigureForTesting(mockDb);

      expect(mockDb.executedStatements, contains('PRAGMA foreign_keys = ON;'));
      expect(mockDb.executedStatements, contains('PRAGMA journal_mode = WAL;'));
      expect(mockDb.executedStatements, contains('PRAGMA synchronous = NORMAL;'));
      expect(mockDb.executedStatements, contains('PRAGMA cache_size = -32000;'));
      expect(mockDb.executedStatements, contains('PRAGMA temp_store = MEMORY;'));
      expect(mockDb.executedStatements, contains('PRAGMA busy_timeout = 5000;'));
      expect(mockDb.executedStatements, contains('PRAGMA auto_vacuum = INCREMENTAL;'));
    });

    test('PRAGMAs are executed in the safe operational sequence', () async {
      await dbHelper.onConfigureForTesting(mockDb);

      final statements = mockDb.executedStatements;
      expect(statements.length, 7);

      // Verify sequence: foreign keys first, WAL journal mode early, then tuning
      final fkIndex = statements.indexOf('PRAGMA foreign_keys = ON;');
      final walIndex = statements.indexOf('PRAGMA journal_mode = WAL;');
      final syncIndex = statements.indexOf('PRAGMA synchronous = NORMAL;');
      final busyIndex = statements.indexOf('PRAGMA busy_timeout = 5000;');

      expect(fkIndex, 0, reason: 'Foreign keys must be enabled at the start of configuration');
      expect(walIndex, lessThan(syncIndex), reason: 'WAL mode should precede synchronous tuning');
      expect(busyIndex, greaterThan(0), reason: 'Busy timeout must be configured');
    });

    test('onConfigure gracefully catches and logs any PRAGMA execution errors without crashing', () async {
      final faultyDb = FaultyMockDatabase();
      // Should not throw an uncaught exception
      await expectLater(dbHelper.onConfigureForTesting(faultyDb), completes);
    });

    test('Concurrent operations handle multiple rapid calls safely', () async {
      // Simulate rapid concurrent onConfigure invocations
      final futures = List.generate(10, (_) => dbHelper.onConfigureForTesting(mockDb));
      await expectLater(Future.wait(futures), completes);
    });
  });
}

class FaultyMockDatabase implements Database {
  @override
  Future<void> execute(String sql, [List<Object?>? arguments]) async {
    throw Exception('Simulated SQLite disk I/O lock or permission error');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
