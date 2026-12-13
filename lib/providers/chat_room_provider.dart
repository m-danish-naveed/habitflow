import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../services/chat_service.dart';
import '../utils/member_stats_calculator.dart';

/// State for one open chat room.
class ChatRoomProvider extends ChangeNotifier {
  ChatRoomProvider(
    this._service, {
    required this.circleId,
    required this.uid,
    required this.onSeen,
  });

  final ChatService _service;
  final String circleId;
  final String uid;
  final void Function(DateTime) onSeen;

  bool _disposed = false;
  StreamSubscription<ChatSnapshot>? _sub;
  Timer? _timer;

  List<ChatMessage> _messages = <ChatMessage>[];
  bool _isLoading = true;
  String? _errorMessage;
  String? _actionError;

  /// Newest first, matching the reversed list.
  List<ChatMessage> get messages => List<ChatMessage>.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get actionError => _actionError;

  void start() {
    _sub = _service.messagesStream(circleId).listen(
      (ChatSnapshot snapshot) {
        _messages = snapshot.messages;

        // A cached empty page means the server has not answered yet, so keep
        // the skeleton instead of flashing "no messages".
        if (snapshot.fromCache && _messages.isEmpty) {
          _isLoading = true;
        } else {
          _isLoading = false;
          _timer?.cancel();
          _timer = null;
        }

        _errorMessage = null;

        final DateTime? newestConfirmed = _newestConfirmed();
        if (newestConfirmed != null) {
          onSeen(newestConfirmed);
        }

        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage =
            "Couldn't load the chat. Check your connection and try again.";
        notifyListeners();
      },
    );

    // Being offline must not show a skeleton forever.
    _timer = Timer(const Duration(seconds: 4), () {
      if (!_disposed && _isLoading) {
        _isLoading = false;
        notifyListeners();
      }
    });
  }

  DateTime? _newestConfirmed() {
    for (final ChatMessage message in _messages) {
      if (!message.isPending) {
        return message.createdAt;
      }
    }
    return null;
  }

  void retry() {
    _sub?.cancel();
    _timer?.cancel();
    _sub = null;
    _timer = null;
    _isLoading = true;
    _errorMessage = null;
    start();
  }

  /// Firestore saves the message locally at once and the live stream shows it
  /// immediately, so there is no loading flag and the UI never waits on the
  /// network. The future completes when the server confirms (or fails), which
  /// can take a long time offline.
  Future<bool> send(String text, String senderName) async {
    final String? validation = ChatMessage.validateText(text);
    if (validation != null) {
      _actionError = validation;
      notifyListeners();
      return false;
    }

    try {
      await _service.sendMessage(
        circleId: circleId,
        uid: uid,
        senderName: MemberStatsCalculator.sanitizeName(senderName),
        text: ChatMessage.clean(text),
      );
      return true;
    } on ChatFailure catch (failure) {
      _actionError = failure.message;
      notifyListeners();
      return false;
    } catch (_) {
      _actionError = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteMessage(String messageId) async {
    try {
      await _service.deleteMessage(circleId, messageId);
      return true;
    } on ChatFailure catch (failure) {
      _actionError = failure.message;
      notifyListeners();
      return false;
    } catch (_) {
      _actionError = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }

  void clearActionError() {
    if (_actionError == null) {
      return;
    }
    _actionError = null;
    notifyListeners();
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
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }
}
