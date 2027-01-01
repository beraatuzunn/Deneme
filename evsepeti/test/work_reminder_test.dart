import 'package:evsepeti/notifications/work_reminder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('saati geçmiş gün bir sonraki haftaya kalır', () {
    final friday = DateTime(2027, 1, 1, 19);
    expect(nextWeekdayTime(friday, 5, 18, 0), DateTime(2027, 1, 8, 18));
    expect(nextWeekdayTime(friday, 1, 18, 0), DateTime(2027, 1, 4, 18));
  });
}
