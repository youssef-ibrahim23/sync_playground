
import 'package:flutter/cupertino.dart';
import 'package:local_remote_drift/local_remote_drift.dart';
import 'package:local_remote_synchronization/local_remote_synchronization.dart';

import '../local/app_database.dart';

class RecordRepository {
  RecordRepository({
    required this.database,
    required this.localStorage,
  });

  final AppDatabase database;
  final DriftLocalStorageAdapter localStorage;

  Future<void> createRecord({
    required String id,
    required String title,
  }) async {
    debugPrint('🟢 [CREATE] Starting: $id');

    await localStorage.runWithTransaction((outbox) async {
      debugPrint('📦 [DRIFT] Inserting record...');

      await database.into(database.testRecords).insert(
        TestRecordsCompanion.insert(
          id: id,
          title: title,
          updatedAt: DateTime.now(),
        ),
      );

      debugPrint('✅ [DRIFT] Record inserted');

      debugPrint('📤 [OUTBOX] Enqueuing operation...');

      final operation = await outbox.enqueue(
        LocalMutation(
          entityType: 'test_record',
          entityId: id,
          type: SyncOperationType.create,
          payload: {
            'id': id,
            'title': title,
            'updatedAt': DateTime.now().toUtc().toIso8601String(),
          },
        ),
      );

      debugPrint('✅ [OUTBOX] Operation enqueued');
      debugPrint('   Operation ID: ${operation.operationId}');
    });

    debugPrint('🎉 [CREATE] Transaction committed: $id');
  }
}
