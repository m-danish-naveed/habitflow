import 'package:flutter_test/flutter_test.dart';
import 'package:habitflow/services/chat_read_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('nothing stored yet gives null', () async {
    expect(await ChatReadService().lastSeen('u1', 'C1'), isNull);
  });

  test('a marked time is returned exactly, including microseconds', () async {
    final ChatReadService service = ChatReadService();
    final DateTime time = DateTime(2026, 12, 12, 9, 5, 0, 123, 456);

    await service.markSeen('u1', 'C1', time);

    final DateTime? loaded = await ChatReadService().lastSeen('u1', 'C1');
    expect(loaded, time);
    expect(loaded!.microsecond, 456);
  });

  test('an earlier time never overwrites a later one', () async {
    final ChatReadService service = ChatReadService();
    final DateTime later = DateTime(2026, 12, 12, 12);
    final DateTime earlier = DateTime(2026, 12, 12, 10);

    await service.markSeen('u1', 'C1', later);
    await service.markSeen('u1', 'C1', earlier);

    expect(await service.lastSeen('u1', 'C1'), later);
  });

  test('different users and circles are independent', () async {
    final ChatReadService service = ChatReadService();
    final DateTime a = DateTime(2026, 12, 12, 10);
    final DateTime b = DateTime(2026, 12, 12, 11);

    await service.markSeen('u1', 'C1', a);
    await service.markSeen('u1', 'C2', b);
    await service.markSeen('u2', 'C1', b);

    expect(await service.lastSeen('u1', 'C1'), a);
    expect(await service.lastSeen('u1', 'C2'), b);
    expect(await service.lastSeen('u2', 'C1'), b);
    expect(await service.lastSeen('u2', 'C2'), isNull);
  });
}
