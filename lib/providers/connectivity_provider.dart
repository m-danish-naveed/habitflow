// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/connectivity_service.dart';

/// What the banner should show.
enum BannerState { hidden, offline, reconnected }

/// Tracks connectivity and the debounced banner state.
class ConnectivityProvider extends ChangeNotifier {
  ConnectivityProvider(
    this._service, {
    Duration offlineDelay = const Duration(seconds: 2),
    Duration reconnectedDisplay = const Duration(seconds: 2),
  }) : _offlineDelay = offlineDelay,
       _reconnectedDisplay = reconnectedDisplay;

  final ConnectivityService _service;
  final Duration _offlineDelay;
  final Duration _reconnectedDisplay;

  bool _disposed = false;
  bool _online = true;
  BannerState _bannerState = BannerState.hidden;

  Timer? _offlineTimer;
  Timer? _reconnectedTimer;
  StreamSubscription<bool>? _sub;

  /// Immediate flag for the action guards.
  bool get isOffline => !_online;
  BannerState get bannerState => _bannerState;

  Future<void> start() async {
    // Assume online until told otherwise, so there is no flash of a false
    // offline state at startup.
    bool online = true;
    try {
      online = await _service.checkOnline();
    } catch (_) {
      online = true;
    }
    if (_disposed) {
      return;
    }
    _handle(online);

    _sub = _service.onlineStream.listen(
      _handle,
      onError: (Object error) {
        // Connectivity errors are not worth surfacing.
      },
    );
  }

  void _handle(bool online) {
    final bool changed = _online != online;
    _online = online;
    if (changed) {
      notifyListeners();
    }

    if (!online) {
      _reconnectedTimer?.cancel();
      _reconnectedTimer = null;

      // Already offline or counting down: nothing more to do.
      if (_bannerState == BannerState.offline || _offlineTimer != null) {
        return;
      }

      // Debounced: a quick network blip should not flash a banner.
      _offlineTimer = Timer(_offlineDelay, () {
        _offlineTimer = null;
        if (_disposed) {
          return;
        }
        _bannerState = BannerState.offline;
        notifyListeners();
      });
      return;
    }

    _offlineTimer?.cancel();
    _offlineTimer = null;

    if (_bannerState == BannerState.offline) {
      _bannerState = BannerState.reconnected;
      notifyListeners();

      _reconnectedTimer?.cancel();
      _reconnectedTimer = Timer(_reconnectedDisplay, () {
        _reconnectedTimer = null;
        if (_disposed) {
          return;
        }
        _bannerState = BannerState.hidden;
        notifyListeners();
      });
    }
  }

  @override
  void notifyListeners() {
    if (_disposed) {
      return;
    }
    super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _offlineTimer?.cancel();
    _reconnectedTimer?.cancel();
    _sub?.cancel();
    super.dispose();
  }
}
