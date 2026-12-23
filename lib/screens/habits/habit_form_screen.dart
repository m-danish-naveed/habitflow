import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/habit.dart';
import '../../providers/habit_provider.dart';
import '../../providers/connectivity_provider.dart';
import '../../providers/reminder_coordinator.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/reminder_time.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/category_selector.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/day_picker.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/section_header.dart';

/// Creates a habit when [habit] is null, edits it otherwise.
class HabitFormScreen extends StatefulWidget {
  const HabitFormScreen({super.key, this.habit});

  final Habit? habit;

  bool get isEditing => habit != null;

  @override
  State<HabitFormScreen> createState() => _HabitFormScreenState();
}

class _HabitFormScreenState extends State<HabitFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();

  String _category = HabitCategories.defaultCategory;
  List<int> _selectedDays = <int>[1, 2, 3, 4, 5, 6, 7];
  bool _reminderEnabled = false;
  TimeOfDay? _reminderTime;
  bool _saveAttempted = false;

  @override
  void initState() {
    super.initState();

    // Edit mode: prefill every field from the habit being edited.
    final Habit? habit = widget.habit;
    if (habit != null) {
      _titleController.text = habit.title;
      _descriptionController.text = habit.description;
      _category = habit.category;
      _selectedDays = List<int>.from(habit.scheduledDays);

      final ({int hour, int minute})? reminder = ReminderTime.parse(
        habit.reminderTime,
      );
      _reminderEnabled = reminder != null;
      _reminderTime = reminder == null
          ? null
          : TimeOfDay(hour: reminder.hour, minute: reminder.minute);
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      final HabitProvider habitProvider = context.read<HabitProvider>();
      habitProvider.clearActionError();

      // The habit may have been deleted from another device while the list
      // was open. Editing a missing document would only fail on save, so
      // leave the form with a message instead of showing stale data.
      if (habit != null && habitProvider.habitById(habit.id) == null) {
        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(
          const SnackBar(content: Text('That habit no longer exists')),
        );
      }
    });
  }

  @override
  void dispose() {
    // Controllers hold resources, so always free them with the widget.
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// Opens the time picker when the reminder switch is turned on.
  Future<void> _toggleReminder(bool value) async {
    if (!value) {
      setState(() => _reminderEnabled = false);
      return;
    }

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (!mounted) {
      return;
    }
    if (picked == null) {
      // Cancelling the picker leaves the reminder off.
      setState(() => _reminderEnabled = false);
      return;
    }

    setState(() {
      _reminderEnabled = true;
      _reminderTime = picked;
    });

    // A reminder is useless without permission, so ask right away.
    final ReminderCoordinator coordinator = context.read<ReminderCoordinator>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool granted = await coordinator.ensurePermission();
    if (!mounted) {
      return;
    }
    if (!granted) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are off, so this reminder will not appear until '
            'you turn them on in your phone settings. '
            'Your reminder is still saved.',
          ),
        ),
      );
    }
  }

  /// Lets the user change an already enabled reminder.
  Future<void> _pickReminderTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime ?? const TimeOfDay(hour: 8, minute: 0),
    );
    if (!mounted || picked == null) {
      return;
    }
    setState(() => _reminderTime = picked);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saveAttempted = true);

    final bool formValid = _formKey.currentState?.validate() ?? false;
    final bool daysValid = Habit.validateDays(_selectedDays) == null;
    if (!formValid || !daysValid) {
      return;
    }

    final HabitProvider habitProvider = context.read<HabitProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool isEditing = widget.isEditing;
    final bool offline = context.read<ConnectivityProvider>().isOffline;

    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();
    final TimeOfDay? time = _reminderTime;
    final String? reminderTime = _reminderEnabled && time != null
        ? ReminderTime.format(time.hour, time.minute)
        : null;

    // Built from the original habit so id, createdAt and isActive survive.
    // copyWith cannot clear reminderTime back to null, so the reminder could
    // never be turned off if we went through it here.
    final Habit habit = isEditing
        ? Habit(
            id: widget.habit!.id,
            title: title,
            category: _category,
            description: description,
            scheduledDays: _selectedDays,
            reminderTime: reminderTime,
            isActive: widget.habit!.isActive,
            createdAt: widget.habit!.createdAt,
          )
        : Habit(
            id: '', // placeholder: the service creates the id
            title: title,
            category: _category,
            description: description,
            scheduledDays: _selectedDays,
            reminderTime: reminderTime,
            isActive: true,
            createdAt:
                DateTime.now(), // placeholder: service writes the real one
          );

    final bool ok = isEditing
        ? await habitProvider.updateHabit(habit)
        : await habitProvider.addHabit(habit);

    if (!mounted) {
      return;
    }
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            habitProvider.actionError ??
                'Something went wrong. Please try again.',
          ),
        ),
      );
      return;
    }

    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          offline
              ? 'Saved on this phone. It will sync when you are back online.'
              : isEditing
              ? 'Habit updated'
              : 'Habit added',
        ),
      ),
    );
  }

  /// Same confirm-and-delete flow as the swipe action.
  Future<void> _delete() async {
    final Habit? habit = widget.habit;
    if (habit == null) {
      return;
    }

    final bool deleted = await confirmAndDeleteHabit(context, habit);
    if (!mounted) {
      return;
    }
    if (deleted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isSaving = context.watch<HabitProvider>().isSaving;
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String reminderLabel = _reminderEnabled
        ? ReminderTime.display(
            _reminderTime == null
                ? null
                : ReminderTime.format(
                    _reminderTime!.hour,
                    _reminderTime!.minute,
                  ),
          )
        : 'No reminder';

    return Scaffold(
      backgroundColor: tokens.background,
      appBar: AppBar(toolbarHeight: 48, leading: const BackButton()),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    Insets.screenH,
                    Gap.x8,
                    Insets.screenH,
                    Gap.x24,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Large boxless title field, like a page heading.
                      TextFormField(
                        controller: _titleController,
                        validator: Habit.validateTitle,
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        maxLines: 2,
                        style: textTheme.displayMedium,
                        decoration: InputDecoration(
                          hintText: 'Habit name',
                          hintStyle: textTheme.displayMedium?.copyWith(
                            color: tokens.inkFaint,
                          ),
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                        ),
                      ),
                      const SizedBox(height: Gap.x24),
                      const SectionHeader('Category'),
                      CategorySelector(
                        selected: _category,
                        onChanged: (value) => setState(() => _category = value),
                      ),
                      const SizedBox(height: Gap.x24),
                      const SectionHeader('Repeat on'),
                      DayPicker(
                        selectedDays: _selectedDays,
                        errorText: _saveAttempted
                            ? Habit.validateDays(_selectedDays)
                            : null,
                        onChanged: (days) =>
                            setState(() => _selectedDays = days),
                      ),
                      const SizedBox(height: Gap.x24),
                      const SectionHeader('Reminder'),
                      AppCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Gap.x16,
                          vertical: Gap.x4,
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.alarm_rounded,
                            color: tokens.inkMuted,
                          ),
                          title: Text(
                            'Reminder time',
                            style: textTheme.titleMedium,
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              reminderLabel,
                              style: textTheme.bodyMedium?.copyWith(
                                color: tokens.inkMuted,
                              ),
                            ),
                          ),
                          trailing: Switch(
                            value: _reminderEnabled,
                            onChanged: _toggleReminder,
                          ),
                          onTap: _reminderEnabled ? _pickReminderTime : null,
                        ),
                      ),
                      const SizedBox(height: Gap.x24),
                      AppTextField(
                        controller: _descriptionController,
                        label: 'Notes (optional)',
                        maxLines: 3,
                        validator: (value) {
                          final String notes = value?.trim() ?? '';
                          if (notes.length > 200) {
                            return 'Notes must be 200 characters or fewer';
                          }
                          return null;
                        },
                      ),
                      if (widget.isEditing) ...[
                        const SizedBox(height: Gap.x16),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _delete,
                            style: TextButton.styleFrom(
                              foregroundColor: tokens.error,
                              minimumSize: const Size(48, 48),
                            ),
                            child: const Text('Delete habit'),
                          ),
                        ),
                      ],
                      const SizedBox(height: Gap.x16),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.background,
                  border: Border(top: BorderSide(color: tokens.border)),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Insets.screenH,
                    Gap.x12,
                    Insets.screenH,
                    Gap.x16,
                  ),
                  child: PrimaryButton(
                    label: widget.isEditing ? 'Save changes' : 'Save habit',
                    isLoading: isSaving,
                    onPressed: _save,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
