import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/chat_date_label.dart';

void main() {
  final DateTime now = DateTime(2026, 12, 12, 15, 0);

  group('ChatDateLabel.label', () {
    test('today', () {
      expect(ChatDateLabel.label(DateTime(2026, 12, 12, 9), now), 'Today');
    });

    test('yesterday', () {
      expect(
        ChatDateLabel.label(DateTime(2026, 12, 11, 19), now),
        'Yesterday',
      );
    });

    test('an earlier day this year', () {
      expect(
        ChatDateLabel.label(DateTime(2026, 12, 7), now),
        'Mon, 7 Dec',
      );
    });

    test('a day in another year', () {
      expect(
        ChatDateLabel.label(DateTime(2025, 12, 31), now),
        '31 Dec 2025',
      );
    });
  });

  test('time formats in 12 hour style', () {
    // Newer ICU data uses a narrow no-break space before AM/PM.
    final String text = ChatDateLabel.time(
      DateTime(2026, 12, 12, 9, 5),
    ).replaceAll('\u202F', ' ').replaceAll('\u00A0', ' ');

    expect(text, '9:05 AM');
  });
}
