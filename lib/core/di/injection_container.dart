import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get_it/get_it.dart';
import 'package:local_remote_drift/local_remote_drift.dart';
import 'package:local_remote_firestore/local_remote_firestore.dart';
import 'package:local_remote_synchronization/local_remote_synchronization.dart';

import '../../data/local/app_database.dart';
import '../../data/repositories/record_repository.dart';
import '../../data/sync/connectivity_provider_impl.dart';

final sl = GetIt.instance;

Future<void> configureDependencies() async {
  // 1. Database
  final database = AppDatabase();
  sl.registerSingleton<AppDatabase>(database);

  // 2. Local Storage Adapter
  final localStorage = DriftLocalStorageAdapter(
    database: sl<AppDatabase>(),
  );
  await localStorage.ensureInitialized();
  sl.registerSingleton<DriftLocalStorageAdapter>(localStorage);

  // 3. Remote Sync Adapter
  sl.registerLazySingleton<RemoteSyncAdapter>(
    () => FirestoreRemoteSyncAdapter(
      firestore: FirebaseFirestore.instance,
      entityMapping: {
        'test_record': FirestoreEntityConfig(
          collectionPath: 'test_records',
          versionField: 'version',
        ),
      },
    ),
  );

  // 4. Connectivity Provider
  sl.registerLazySingleton<ConnectivityProvider>(
    () => ConnectivityProviderImpl(Connectivity()),
  );

  // 5. Sync Engine
  final syncEngine = SyncEngine(
    localStorage: sl<DriftLocalStorageAdapter>(),
    remoteSync: sl<RemoteSyncAdapter>(),
    connectivity: sl<ConnectivityProvider>(),
    config: SyncEngineConfig(
      batchSize: 20,
      maxConcurrency: 3,
      syncOnStart: true,
      syncOnConnectivityRestore: true,
    ),
  );
  await syncEngine.start();
  sl.registerSingleton<SyncEngine>(syncEngine);

  // 6. Repository
  sl.registerLazySingleton<RecordRepository>(
    () => RecordRepository(
      database: sl<AppDatabase>(),
      localStorage: sl<DriftLocalStorageAdapter>(),
    ),
  );
}

Future<void> disposeDependencies() async {
  await sl<SyncEngine>().dispose();
  await sl<DriftLocalStorageAdapter>().dispose();
  await sl<AppDatabase>().close();
}
