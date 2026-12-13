import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/app_lock_provider.dart';
import 'lock_screen.dart';

/// Covers every screen, dialog and bottom sheet while the app is locked.
class AppLockGate extends StatefulWidget {
  const AppLockGate({
    super.key,
    required this.signedIn,
    required this.child,
  });

  final bool signedIn;
  final Widget child;

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate>
    with WidgetsBindingObserver {
  bool _focusScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Cold start: ask for the unlock right away.
    final AppLockProvider lock = context.read<AppLockProvider>();
    if (lock.locked && widget.signedIn) {
      _scheduleUnlock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    final AppLockProvider lock = context.read<AppLockProvider>();

    // `hidden` and `paused` only. `inactive` also fires for the notification
    // shade and system dialogs, which should not arm the lock.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      lock.onBackgrounded();
    } else if (state == AppLifecycleState.resumed) {
      final bool prompt = lock.onResumed(signedIn: widget.signedIn);
      if (prompt) {
        _scheduleUnlock();
      }
    }
  }

  void _scheduleUnlock() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _unlock();
    });
  }

  Future<void> _unlock() async {
    final AppLockProvider lock = context.read<AppLockProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    await lock.unlock();
    if (!mounted) {
      return;
    }

    final String? notice = lock.takeNotice();
    if (notice != null) {
      messenger.showSnackBar(SnackBar(content: Text(notice)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLockProvider lock = context.watch<AppLockProvider>();
    final bool showLock = lock.enabled && lock.locked && widget.signedIn;

    if (showLock && !_focusScheduled) {
      _focusScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
      });
    } else if (!showLock) {
      _focusScheduled = false;
    }

    return Stack(
      children: [
        ExcludeSemantics(
          excluding: showLock,
          child: ExcludeFocus(
            excluding: showLock,
            child: widget.child,
          ),
        ),
        if (showLock)
          Positioned.fill(
            child: LockScreen(onUnlock: _unlock),
          ),
      ],
    );
  }
}
