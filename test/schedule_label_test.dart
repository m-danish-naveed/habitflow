import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/utils/schedule_label.dart';

void main() {
  group('ScheduleLabel.describe', () {
    test('no valid days', () {
      expect(ScheduleLabel.describe(<int>[]), 'No days');
      expect(ScheduleLabel.describe(<int>[0, 8, -1]), 'No days');
    });

    test('all seven days', () {
      expect(
        ScheduleLabel.describe(<int>[7, 6, 5, 4, 3, 2, 1]),
        'Every day',
      );
    });

    test('weekdays and weekends', () {
      expect(
        ScheduleLabel.describe(<int>[1, 2, 3, 4, 5]),
        'Weekdays',
      );
      expect(ScheduleLabel.describe(<int>[7, 6]), 'Weekends');
    });

    test('six days names the missing day', () {
      expect(
        ScheduleLabel.describe(<int>[1, 2, 3, 4, 5, 6]),
        'Every day except Sunday',
      );
      expect(
        ScheduleLabel.describe(<int>[7, 2, 3, 4, 5, 6]),
        'Every day except Monday',
      );
    });

    test('any other set lists short names', () {
      expect(ScheduleLabel.describe(<int>[1, 3, 5]), 'Mon, Wed, Fri');
      expect(ScheduleLabel.describe(<int>[2]), 'Tue');
      expect(ScheduleLabel.describe(<int>[2, 4, 6, 7, 1]), 'Mon, Tue, Thu, Sat, Sun');
    });

    test('duplicates, unsorted values and junk are handled', () {
      expect(
        ScheduleLabel.describe(<int>[3, 1, 1, 3, 2]),
        'Mon, Tue, Wed',
      );
      expect(ScheduleLabel.describe(<int>[8, 1, 0, -3]), 'Mon');
    });
  });
}
