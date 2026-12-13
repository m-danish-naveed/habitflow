import 'package:shared_preferences/shared_preferences.dart';

/// The only place chat read markers are stored on this device.
class ChatReadService {
  static const String _prefix = 'chat_seen_';

  String _key(String uid, String circleId) => '$_prefix${uid}_$circleId';

  /// The last time the user opened this chat, or null when unknown.
  /// Microseconds keep the exact server precision.
  Future<DateTime?> lastSeen(String uid, String circleId) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? micros = prefs.getInt(_key(uid, circleId));
      if (micros == null) {
        return null;
      }
      return DateTime.fromMicrosecondsSinceEpoch(micros);
    } catch (_) {
      return null;
    }
  }

  /// Stores [time] only when it is later than what is already stored.
  Future<void> markSeen(String uid, String circleId, DateTime time) async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String key = _key(uid, circleId);
      final int? current = prefs.getInt(key);
      if (current != null && current >= time.microsecondsSinceEpoch) {
        return; // Never go backwards.
      }
      await prefs.setInt(key, time.microsecondsSinceEpoch);
    } catch (_) {
      // Storage errors are swallowed: a dot may reappear, nothing breaks.
    }
  }
}
