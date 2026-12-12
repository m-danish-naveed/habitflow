import 'package:cloud_firestore/cloud_firestore.dart';

/// The habit categories used across the app.
class HabitCategories {
  const HabitCategories._();

  static const List<String> all = <String>[
    'Study',
    'Health',
    'Fitness',
    'Personal',
  ];

  static const String defaultCategory = 'Study';
}

/// A habit definition, stored in Firestore at habits/{id}.
/// Immutable: every field is final.
class Habit {
  const Habit({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.scheduledDays,
    required this.reminderTime,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String category;
  final String description;

  /// Days the habit runs on.
  /// 1 = Monday, 2 = Tuesday ... 7 = Sunday, which is exactly what
  /// DateTime.weekday returns, so no conversion is needed later.
  final List<int> scheduledDays;

  /// "HH:mm" for a daily reminder, or null when reminders are off.
  final String? reminderTime;

  final bool isActive;
  final DateTime createdAt;

  /// The fields written to the Firestore document.
  /// id is left out because it is the document ID, and createdAt is left out
  /// because the service writes FieldValue.serverTimestamp() when creating.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'title': title,
      'category': category,
      'description': description,
      'scheduledDays': scheduledDays,
      'reminderTime': reminderTime,
      'isActive': isActive,
    };
  }

  /// Reads a habits/{id} document defensively: every field has a fallback.
  factory Habit.fromMap(String id, Map<String, dynamic> map) {
    final dynamic rawCreatedAt = map['createdAt'];
    final List<dynamic>? rawDays = map['scheduledDays'] as List<dynamic>?;

    return Habit(
      id: id,
      title: map['title'] as String? ?? '',
      category: map['category'] as String? ?? HabitCategories.defaultCategory,
      description: map['description'] as String? ?? '',
      // Firestore hands back List<dynamic>, so convert each number to int.
      scheduledDays:
          rawDays
              ?.whereType<num>()
              .map((day) => day.toInt())
              .toList() ??
          <int>[],
      reminderTime: map['reminderTime'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      // A server timestamp is null for a moment after the write, so fall
      // back to "now" instead of crashing.
      createdAt: rawCreatedAt is Timestamp
          ? rawCreatedAt.toDate()
          : DateTime.now(),
    );
  }

  /// Returns a copy with the given fields replaced.
  Habit copyWith({
    String? id,
    String? title,
    String? category,
    String? description,
    List<int>? scheduledDays,
    String? reminderTime,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return Habit(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      scheduledDays: scheduledDays ?? this.scheduledDays,
      reminderTime: reminderTime ?? this.reminderTime,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// True when this habit runs on the given date.
  /// Used by the daily checklist in Phase 3.
  bool isScheduledOn(DateTime date) => scheduledDays.contains(date.weekday);

  /// Same 50-character limit as the planned Firestore security rule.
  static String? validateTitle(String? value) {
    final String title = value?.trim() ?? '';
    if (title.isEmpty) {
      return 'Title is required';
    }
    if (title.length > 50) {
      return 'Title must be 50 characters or fewer';
    }
    return null;
  }

  /// A habit must run on at least one day of the week.
  static String? validateDays(List<int> days) {
    if (days.isEmpty) {
      return 'Select at least one day';
    }
    return null;
  }
}
