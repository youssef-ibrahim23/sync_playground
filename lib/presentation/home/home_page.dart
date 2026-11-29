import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:local_remote_drift/local_remote_drift.dart';
import 'package:local_remote_synchronization/local_remote_synchronization.dart';

import '../../core/di/injection_container.dart';
import '../../data/repositories/record_repository.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _titleController = TextEditingController();

  int _pendingCount = 0;
  String _status = 'Ready';
  bool _isLoading = false;

  late final RecordRepository _recordRepository;
  late final SyncEngine _syncEngine;

  @override
  void initState() {
    super.initState();
    _recordRepository = sl<RecordRepository>();
    _syncEngine = sl<SyncEngine>();

    sl<DriftLocalStorageAdapter>()
        .watchPendingCount()
        .listen((pendingCount) {
      if (!mounted) return;
      setState(() => _pendingCount = pendingCount);
    });
  }

  Future<void> _createRecord() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    setState(() {
      _isLoading = true;
      _status = 'Creating record...';
    });

    debugPrint('🟢 [UI] Create button pressed');

    try {
      final recordId = DateTime.now().microsecondsSinceEpoch.toString();
      await _recordRepository.createRecord(
        id: recordId,
        title: title,
      );

      debugPrint('✅ [UI] Create completed successfully');
      debugPrint('🔄 [AUTO SYNC] Triggering sync after create...');

      final report = await _syncEngine.syncNow();
      debugPrint('📊 [AUTO SYNC] Report: $report');

      _titleController.clear();
      if (!mounted) return;
      setState(() => _status = 'Record created and synced');
    } catch (error, stackTrace) {
      debugPrint('❌ [UI] Create failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (!mounted) return;
      setState(() => _status = 'Error: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _syncNow() async {
    setState(() {
      _isLoading = true;
      _status = 'Syncing...';
    });

    try {
      debugPrint('🔄 [SYNC] Starting manual sync...');

      final report = await _syncEngine.syncNow();

      debugPrint('📊 [SYNC] Report: $report');
      debugPrint('🏁 [SYNC] Cycle finished');

      // Debug: fetch and print Firestore documents
      await _logFirestoreDocuments();

      if (!mounted) return;
      setState(() {
        _status = 'Sync completed: $report';
      });
    } catch (error) {
      debugPrint('❌ [SYNC] Sync error: $error');
      if (!mounted) return;
      setState(() => _status = 'Sync error: $error');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _logFirestoreDocuments() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('test_records')
          .get();

      debugPrint('☁️ [FIRESTORE] Documents count: ${snapshot.docs.length}');
      for (final doc in snapshot.docs) {
        debugPrint('☁️ [FIRESTORE] ID: ${doc.id} | Data: ${doc.data()}');
      }
    } catch (e) {
      debugPrint('❌ [FIRESTORE] Failed to fetch documents: $e');
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sync Playground'),
        elevation: 2,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Record title',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading ? null : _createRecord,
              icon: const Icon(Icons.add),
              label: const Text('Create Record'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _isLoading ? null : _syncNow,
              icon: const Icon(Icons.sync),
              label: const Text('Sync Now'),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              'Pending Operations: $_pendingCount',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              'Status: $_status',
              style: const TextStyle(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }
}
