import '../reminders/reminder.dart';

export '../reminders/reminder_plan.dart' show nextWeekdayTime;

/// Eski sürümün telefonda tuttuğu "iş çıkışı" hatırlatması. Açıksa ilk
/// açılışta tekrarlayan hatırlatıcıya taşınır.
class WorkReminder {
  const WorkReminder({
    this.isOn = false,
    this.hour = 18,
    this.minute = 0,
    this.days = const {1, 2, 3, 4, 5},
  });

  final bool isOn;
  final int hour;
  final int minute;

  /// 1 = Pazartesi ... 7 = Pazar.
  final Set<int> days;

  Reminder toReminder({required String id, required String createdBy}) =>
      Reminder(
        id: id,
        title: 'İş çıkışı',
        createdBy: createdBy,
        type: ReminderType.degisken,
        recurrence: Recurrence(
          rule: RepeatRule.haftalik,
          hour: hour,
          minute: minute,
          days: days,
        ),
      );
}
