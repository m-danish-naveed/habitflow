import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../services/chat_read_service.dart';
import '../services/chat_service.dart';
import '../utils/unread_logic.dart';

/// Tracks unread dots for every circle the user belongs to.
class ChatProvider extends ChangeNotifier {
  ChatProvider(this._messages, this._reads);

  final ChatService _messages;
  final ChatReadService _reads;

  bool _disposed = false;
  String? _uid;

  final Map<String, StreamSubscription<ChatMessage?>> _subs =
      <String, StreamSubscription<ChatMessage?>>{};
  final Map<String, ChatMessage?> _latest = <String, ChatMessage?>{};
  final Map<String, DateTime?> _lastSeen = <String, DateTime?>{};
  final Set<String> _seenLoaded = <String>{};

  bool hasUnread(String circleId) {
    if (!_seenLoaded.contains(circleId)) {
      return false;
    }
    return UnreadLogic.isUnread(
      latest: _latest[circleId],
      lastSeen: _lastSeen[circleId],
      myUid: _uid,
    );
  }

  bool get anyUnread => _subs.keys.any(hasUnread);

  /// Called from a proxy provider while the widget tree builds.
  void updateCircles(
    String? uid,
    List<String> circleIds, {
    required bool ready,
  }) {
    if (uid != _uid) {
      _cancelAll();
      _latest.clear();
      _lastSeen.clear();
      _seenLoaded.clear();
      _uid = uid;
    }

    if (uid == null) {
      return;
    }

    // The circle list is empty while loading; reacting then would drop every
    // subscription.
    if (!ready) {
      return;
    }

    // Drop circles the user left or lost access to.
    for (final String id in _subs.keys.toList()) {
      if (!circleIds.contains(id)) {
        _subs.remove(id)!.cancel();
        _latest.remove(id);
        _lastSeen.remove(id);
        _seenLoaded.remove(id);
      }
    }

    for (final String id in circleIds) {
      if (_subs.containsKey(id)) {
        continue;
      }

      _subs[id] = _messages.latestMessageStream(id).listen(
        (ChatMessage? message) {
          _latest[id] = message;
          notifyListeners();
        },
        onError: (Object error) {
          // Unread dots are nice to have; a stream error is safe to ignore.
        },
      );
      _loadSeen(uid, id);
    }

    // No notifyListeners() here: this runs while the tree is building.
  }

  void _loadSeen(String uid, String circleId) {
    _reads.lastSeen(uid, circleId).then((DateTime? seen) {
      // Ignore late results after dispose, after a user change, or when the
      // circle was removed.
      if (_disposed || _uid != uid || !_subs.containsKey(circleId)) {
        return;
      }

      final DateTime? existing = _lastSeen[circleId];
      // markSeen may have run while this was loading, so keep the later value.
      DateTime? later = existing;
      if (seen != null && (existing == null || seen.isAfter(existing))) {
        later = seen;
      }

      _lastSeen[circleId] = later;
      _seenLoaded.add(circleId);
      notifyListeners();
    });
  }

  Future<void> markSeen(String circleId, DateTime time) async {
    final String? uid = _uid;
    if (uid == null) {
      return;
    }

    final DateTime? existing = _lastSeen[circleId];
    _lastSeen[circleId] = existing == null || time.isAfter(existing)
        ? time
        : existing;
    _seenLoaded.add(circleId);
    notifyListeners();

    await _reads.markSeen(uid, circleId, time);
  }

  void _cancelAll() {
    for (final sub in _subs.values) {
      sub.cancel();
    }
    _subs.clear();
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
    _cancelAll();
    super.dispose();
  }
}
