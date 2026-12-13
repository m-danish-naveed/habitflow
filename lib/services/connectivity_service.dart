import 'package:connectivity_plus/connectivity_plus.dart';

/// Tells the app whether the phone is attached to any network.
class ConnectivityService {
  ConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  /// This only says whether the phone is connected to a network, not whether
  /// the internet really works.
  static bool isOnline(List<ConnectivityResult> results) {
    for (final ConnectivityResult result in results) {
      if (result != ConnectivityResult.none &&
          result != ConnectivityResult.bluetooth) {
        return true;
      }
    }
    return false;
  }

  Future<bool> checkOnline() async {
    try {
      final List<ConnectivityResult> results = await _connectivity
          .checkConnectivity();
      return isOnline(results);
    } catch (_) {
      // Never show a false offline state because of a plugin problem.
      return true;
    }
  }

  Stream<bool> get onlineStream {
    return _connectivity.onConnectivityChanged.map(isOnline).distinct();
  }
}
