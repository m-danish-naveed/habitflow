import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/circle.dart';
import '../providers/circle_provider.dart';
import '../providers/circle_stats_coordinator.dart';
import '../utils/circle_code.dart';
import 'app_text_field.dart';
import 'circle_code_card.dart';
import 'primary_button.dart';

/// Bottom sheet for creating a new circle.
Future<void> showCreateCircleSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _CreateCircleSheet(parentContext: context),
  );
}

/// Bottom sheet for joining a circle with a code.
Future<void> showJoinCircleSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const _JoinCircleSheet(),
  );
}

/// Confirmation dialog shown after a circle is created.
Future<void> showCircleCreatedDialog(BuildContext context, String code) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Circle created'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Share this code with your friends so they can join:',
            ),
            const SizedBox(height: 12),
            CircleCodeCard(code: code),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Done'),
          ),
        ],
      );
    },
  );
}

class _CreateCircleSheet extends StatefulWidget {
  const _CreateCircleSheet({required this.parentContext});

  /// The screen context, kept for after the sheet is popped.
  final BuildContext parentContext;

  @override
  State<_CreateCircleSheet> createState() => _CreateCircleSheetState();
}

class _CreateCircleSheetState extends State<_CreateCircleSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<CircleProvider>().clearActionError();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final CircleProvider circleProvider = context.read<CircleProvider>();
    final BuildContext parentContext = widget.parentContext;
    final stats = context.read<CircleStatsCoordinator>().currentStats();

    if (stats == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Your progress is still loading. Try again in a moment.'),
        ),
      );
      return;
    }

    final String? code = await circleProvider.createCircle(
      _controller.text.trim(),
      stats,
    );
    if (!mounted) {
      return;
    }
    if (code == null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            circleProvider.actionError ??
                'Something went wrong. Please try again.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop();
    if (parentContext.mounted) {
      showCircleCreatedDialog(parentContext, code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSaving = context.watch<CircleProvider>().isSaving;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Create a circle',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _controller,
              label: 'Circle name',
              hint: 'e.g. Study buddies',
              prefixIcon: Icons.groups_outlined,
              validator: Circle.validateName,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Create circle',
              isLoading: isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _JoinCircleSheet extends StatefulWidget {
  const _JoinCircleSheet();

  @override
  State<_JoinCircleSheet> createState() => _JoinCircleSheetState();
}

class _JoinCircleSheetState extends State<_JoinCircleSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<CircleProvider>().clearActionError();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final CircleProvider circleProvider = context.read<CircleProvider>();
    final stats = context.read<CircleStatsCoordinator>().currentStats();

    if (stats == null) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Your progress is still loading. Try again in a moment.'),
        ),
      );
      return;
    }

    final bool ok = await circleProvider.joinCircle(
      _controller.text,
      stats,
    );
    if (!mounted) {
      return;
    }
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            circleProvider.actionError ??
                'Something went wrong. Please try again.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop();
    messenger.showSnackBar(
      const SnackBar(content: Text('You joined the circle')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isSaving = context.watch<CircleProvider>().isSaving;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Join a circle',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            AppTextField(
              controller: _controller,
              label: 'Invite code',
              hint: 'e.g. K7M-Q2X',
              prefixIcon: Icons.vpn_key_outlined,
              textCapitalization: TextCapitalization.characters,
              validator: CircleCode.validate,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _save(),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Join circle',
              isLoading: isSaving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
