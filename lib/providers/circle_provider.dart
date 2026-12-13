import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/circle.dart';
import '../models/circle_member.dart';
import '../models/member_stats.dart';
import '../services/circle_service.dart';
import '../utils/circle_code.dart';

/// Circles, the selected circle's members and the circle actions.
class CircleProvider extends ChangeNotifier {
  CircleProvider(this._service);

  static const String _circlesErrorMessage =
      "Couldn't load your circles. Check your connection and try again.";
  static const String _membersErrorMessage =
      "Couldn't load the leaderboard. Check your connection and try again.";

  final CircleService _service;

  StreamSubscription<List<Circle>>? _circleSub;
  StreamSubscription<List<CircleMember>>? _memberSub;

  String? _uid;
  List<Circle> _circles = <Circle>[];
  bool _isLoading = false;
  String? _errorMessage;

  String? _selectedId;
  List<CircleMember> _members = <CircleMember>[];
  bool _membersLoading = false;
  String? _membersError;

  bool _isSaving = false;
  String? _actionError;

  List<Circle> get circles => List<Circle>.unmodifiable(_circles);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Circle? get selectedCircle {
    final String? id = _selectedId;
    if (id == null) {
      return null;
    }
    for (final Circle circle in _circles) {
      if (circle.id == id) {
        return circle;
      }
    }
    return null;
  }

  List<CircleMember> get members => List<CircleMember>.unmodifiable(_members);
  bool get membersLoading => _membersLoading;
  String? get membersError => _membersError;

  bool get isSaving => _isSaving;
  String? get actionError => _actionError;

  /// Follows the signed-in user and clears everything on logout.
  void updateUser(String? uid) {
    if (uid == _uid) {
      return;
    }

    _circleSub?.cancel();
    _memberSub?.cancel();
    _circleSub = null;
    _memberSub = null;
    _uid = uid;

    if (uid == null) {
      _circles = <Circle>[];
      _isLoading = false;
      _errorMessage = null;
      _selectedId = null;
      _members = <CircleMember>[];
      _membersLoading = false;
      _membersError = null;
      _isSaving = false;
      _actionError = null;
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _selectedId = null;
    _members = <CircleMember>[];
    _membersLoading = false;
    _membersError = null;

    // No notifyListeners() here: this runs from ChangeNotifierProxyProvider
    // while the widget tree is building. The stream callbacks notify instead.
    _subscribeToCircles(uid);
  }

  void _subscribeToCircles(String uid) {
    _circleSub = _service.myCirclesStream(uid).listen(
      (List<Circle> circles) {
        _circles = circles;
        _isLoading = false;
        _errorMessage = null;

        final bool selectionMissing =
            _selectedId == null ||
            !circles.any((circle) => circle.id == _selectedId);

        if (selectionMissing) {
          _selectedId = circles.isEmpty ? null : circles.first.id;
          _listenToMembers();
        }

        notifyListeners();
      },
      onError: (Object error) {
        _isLoading = false;
        _errorMessage = _circlesErrorMessage;
        notifyListeners();
      },
    );
  }

  void selectCircle(String id) {
    if (!_circles.any((circle) => circle.id == id) || id == _selectedId) {
      return;
    }
    _selectedId = id;
    _listenToMembers();
    notifyListeners();
  }

  /// Only the selected circle is listened to, so reads stay low.
  void _listenToMembers() {
    _memberSub?.cancel();
    _memberSub = null;
    _members = <CircleMember>[];
    _membersError = null;

    final String? selected = _selectedId;
    if (selected == null) {
      _membersLoading = false;
      return;
    }

    _membersLoading = true;
    _memberSub = _service.membersStream(selected).listen(
      (List<CircleMember> members) {
        _members = members;
        _membersLoading = false;
        _membersError = null;
        notifyListeners();
      },
      onError: (Object error) {
        _membersLoading = false;
        _membersError = _membersErrorMessage;
        notifyListeners();
      },
    );
  }

  void retry() {
    final String? uid = _uid;
    if (uid == null) {
      return;
    }

    _circleSub?.cancel();
    _memberSub?.cancel();
    _isLoading = true;
    _errorMessage = null;
    _subscribeToCircles(uid);
    _listenToMembers();
    notifyListeners();
  }

  /// Returns the new code, or null when it could not be created.
  Future<String?> createCircle(String name, MemberStats stats) {
    return _run<String?>(
      (uid) async {
        if (_circles.length >= CircleService.maxCirclesPerUser) {
          throw const CircleFailure(
            'You can be in up to 5 circles. Leave one to create another.',
          );
        }

        final String code = await _service.createCircle(
          uid: uid,
          name: name,
          stats: stats,
        );
        _selectedId = code;
        _listenToMembers();
        return code;
      },
      failureValue: null,
    );
  }

  /// Returns true when the join succeeded.
  Future<bool> joinCircle(String code, MemberStats stats) {
    return _run<bool>(
      (uid) async {
        if (_circles.length >= CircleService.maxCirclesPerUser) {
          throw const CircleFailure(
            'You can be in up to 5 circles. Leave one to join another.',
          );
        }

        await _service.joinCircle(uid: uid, code: code, stats: stats);
        _selectedId = CircleCode.normalize(code);
        _listenToMembers();
        return true;
      },
      failureValue: false,
    );
  }

  Future<bool> leaveSelected() {
    final Circle? circle = selectedCircle;
    if (circle == null || _uid == null) {
      _actionError = 'Select a circle first.';
      notifyListeners();
      return Future<bool>.value(false);
    }

    return _run<bool>(
      (uid) async {
        await _service.leaveCircle(uid: uid, circle: circle);
        return true;
      },
      failureValue: false,
    );
  }

  Future<bool> deleteSelected() {
    final Circle? circle = selectedCircle;
    final String? uid = _uid;
    if (circle == null || uid == null) {
      _actionError = 'Select a circle first.';
      notifyListeners();
      return Future<bool>.value(false);
    }
    if (!circle.isOwner(uid)) {
      _actionError = 'Only the owner can delete this circle.';
      notifyListeners();
      return Future<bool>.value(false);
    }

    return _run<bool>(
      (actionUid) async {
        await _service.deleteCircle(uid: actionUid, circle: circle);
        return true;
      },
      failureValue: false,
    );
  }

  /// Owner-only: removes a member and blocks them from rejoining.
  Future<bool> removeMember(String memberUid) {
    final Circle? circle = selectedCircle;
    final String? uid = _uid;
    if (circle == null || uid == null || !circle.isOwner(uid)) {
      _actionError = 'Only the owner can remove members.';
      notifyListeners();
      return Future<bool>.value(false);
    }

    return _run<bool>(
      (actionUid) async {
        await _service.removeMember(
          ownerUid: actionUid,
          circle: circle,
          memberUid: memberUid,
        );
        return true;
      },
      failureValue: false,
    );
  }

  /// One shared path for the four actions.
  /// Returns [failureValue] so the screen can decide what to show.
  Future<T> _run<T>(
    Future<T> Function(String uid) action, {
    required T failureValue,
  }) async {
    final String? uid = _uid;
    if (uid == null || _isSaving) {
      return failureValue;
    }

    _isSaving = true;
    _actionError = null;
    notifyListeners();

    try {
      return await action(uid);
    } on CircleFailure catch (failure) {
      _actionError = failure.message;
      return failureValue;
    } catch (_) {
      _actionError = 'Something went wrong. Please try again.';
      return failureValue;
    } finally {
      _isSaving = false;
      notifyListeners();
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
  void dispose() {
    _circleSub?.cancel();
    _memberSub?.cancel();
    super.dispose();
  }
}
