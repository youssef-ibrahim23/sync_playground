
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:local_remote_synchronization/local_remote_synchronization.dart';

class ConnectivityProviderImpl implements ConnectivityProvider {
  ConnectivityProviderImpl(this._connectivity);

  final Connectivity _connectivity;

  @override
  Future<bool> get isConnected async {
    final results = await _connectivity.checkConnectivity();

    final connected = results.any(
          (result) => result != ConnectivityResult.none,
    );

    debugPrint('🌐 [CONNECTIVITY] Current: $connected');

    return connected;
  }

  @override
  Stream<bool> get onConnectivityChanged {
    return _connectivity.onConnectivityChanged.map((results) {
      final connected = results.any(
            (result) => result != ConnectivityResult.none,
      );

      debugPrint('🌐 [CONNECTIVITY] Changed: $connected');

      return connected;
    });
  }
}
