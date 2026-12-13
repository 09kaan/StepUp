import 'package:fitwalk/services/reminder_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('akşam hatırlatması bugün yürüyüş yapıldıysa bugünü atlar, yapılmadıysa bugün çalar', () {
    final morning = DateTime(2026, 12, 13, 9, 30);

    final notWalked = reminderTimes(now: morning, completedToday: false, days: 3);
    expect(notWalked, [
      DateTime(2026, 12, 13, 19),
      DateTime(2026, 12, 14, 19),
      DateTime(2026, 12, 15, 19),
    ]);

    final walked = reminderTimes(now: morning, completedToday: true, days: 3);
    expect(walked.first, DateTime(2026, 12, 14, 19));
    expect(walked, hasLength(3));

    // Saat 19:00 geçtiyse bugünkü hatırlatma kurulmaz.
    final evening = DateTime(2026, 12, 13, 19, 0);
    expect(reminderTimes(now: evening, completedToday: false, days: 1),
        [DateTime(2026, 12, 14, 19)]);

    // Ay ve yıl sonu geçişinde gün doğru ilerler.
    final newYear = reminderTimes(now: DateTime(2026, 12, 31, 20), completedToday: false, days: 2);
    expect(newYear, [DateTime(2027, 1, 1, 19), DateTime(2027, 1, 2, 19)]);
  });
}
