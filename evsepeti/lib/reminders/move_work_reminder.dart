import '../data/home_repository.dart';
import '../data/models.dart';
import 'reminder.dart';
import 'reminder_scheduler.dart';

/// Eski "iş çıkışı" hatırlatmasını tekrarlayan hatırlatıcıya taşır. Kimlik
/// sabit olduğu için yarıda kalırsa yeniden denemek çift kayıt açmaz.
Future<void> moveWorkReminder(
  ReminderScheduler scheduler,
  HomeRepository repository,
  Session session,
  List<Reminder> current,
) async {
  final old = await scheduler.oldWorkReminder();
  if (old == null) return;
  final id = 'is-cikisi-${session.member.id}';
  if (old.days.isNotEmpty && !current.any((r) => r.id == id)) {
    await repository.importReminder(
      session.homeId,
      old.toReminder(id: id, createdBy: session.member.id),
    );
  }
  // Yalnız kayıt tamamsa silinir; hata olursa eskisi çalmaya devam eder.
  await scheduler.removeOldWorkReminder();
}
