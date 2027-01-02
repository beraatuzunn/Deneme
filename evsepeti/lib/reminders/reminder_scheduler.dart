import '../notifications/work_reminder.dart';
import 'reminder.dart';

/// Hatırlatıcıları bu cihazda kurar. `main.dart` gerçeğini verir.
abstract interface class ReminderScheduler {
  /// Cihazdaki bildirimleri [reminders] ile aynı yapar.
  Future<void> sync(List<Reminder> reminders);

  /// Düğmeye basılınca çağrılmalı (web bunu ister); false: izin yok.
  Future<bool> requestPermission();

  /// Eski sürümde açık kalan "iş çıkışı" hatırlatması; yoksa null.
  Future<WorkReminder?> oldWorkReminder();
  Future<void> removeOldWorkReminder();
}

/// Bildirim kurmaz; testler bunu kullanır.
class NoopReminderScheduler implements ReminderScheduler {
  @override
  Future<void> sync(List<Reminder> reminders) async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<WorkReminder?> oldWorkReminder() async => null;

  @override
  Future<void> removeOldWorkReminder() async {}
}
