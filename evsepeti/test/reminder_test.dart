import 'package:evsepeti/data/in_memory_home_repository.dart';
import 'package:evsepeti/notifications/work_reminder.dart';
import 'package:evsepeti/reminders/move_work_reminder.dart';
import 'package:evsepeti/reminders/reminder.dart';
import 'package:evsepeti/reminders/reminder_plan.dart';
import 'package:evsepeti/reminders/reminder_scheduler.dart';
import 'package:evsepeti/reminders/reminder_sync.dart';
import 'package:flutter_test/flutter_test.dart';

// 2 Ocak 2027 Cumartesi.
final now = DateTime(2027, 1, 2, 10);

Reminder fixed(DateTime at) => Reminder(
  id: 'a',
  title: 'Süt',
  createdBy: 'u',
  type: ReminderType.sabit,
  scheduledAt: at,
);

final variable = Reminder(
  id: 'b',
  title: 'Pazar',
  createdBy: 'u',
  type: ReminderType.degisken,
  times: [DateTime(2027, 1, 2, 18), DateTime(2027, 1, 3, 22)],
  recurrence: const Recurrence(
    rule: RepeatRule.haftaIci,
    hour: 9,
    minute: 0,
  ),
);

class FakeGateway implements NotificationGateway {
  final pending = <int>{};
  var scheduled = 0;

  @override
  Future<Set<int>> pendingIds() async => {...pending};

  @override
  Future<void> schedule(PlannedNotification notification) async {
    scheduled++;
    pending.add(notification.id);
  }

  @override
  Future<void> cancel(int id) async {
    pending.remove(id);
  }
}

class OldReminderScheduler extends NoopReminderScheduler {
  WorkReminder? old = const WorkReminder(isOn: true, days: {1, 5});

  @override
  Future<WorkReminder?> oldWorkReminder() async => old;

  @override
  Future<void> removeOldWorkReminder() async {
    old = null;
  }
}

void main() {
  test('sabit hatırlatıcı bir kez kurulur', () {
    final planned = planNotifications([fixed(DateTime(2027, 1, 2, 18))], now);
    expect(planned, hasLength(1));
    expect(planned.single.repeat, Repeat.once);
    expect(planned.single.at, DateTime(2027, 1, 2, 18));
    expect(planned.single.isPast(now), isFalse);
  });

  test('her zaman noktası ve tekrar günü ayrı kimlik alır', () {
    final planned = planNotifications([variable], now);
    expect(planned, hasLength(7));
    expect({for (final n in planned) n.id}, hasLength(7));
    final weekly = [
      for (final n in planned)
        if (n.repeat == Repeat.weekly) n.at,
    ]..sort();
    expect(weekly.first, DateTime(2027, 1, 4, 9));
    expect(weekly.last, DateTime(2027, 1, 8, 9));
  });

  test('her gün tek bildirimdir, kapalı olan kurulmaz', () {
    const daily = Reminder(
      id: 'c',
      title: 'Ekmek',
      createdBy: 'u',
      type: ReminderType.degisken,
      recurrence: Recurrence(rule: RepeatRule.herGun, hour: 8, minute: 30),
    );
    final planned = planNotifications([daily], now).single;
    expect(planned.repeat, Repeat.daily);
    expect(planned.at, DateTime(2027, 1, 3, 8, 30));
    expect(planNotifications([daily.withOn(false)], now), isEmpty);
    expect(daily.schedule, 'Her gün 08:30');
  });

  test('değişmeyen yeniden kurulmaz, silinince hepsi iptal edilir', () async {
    final gateway = FakeGateway();
    final planned = planNotifications([variable], now);
    var (state, error) = await syncNotifications(
      gateway,
      planned: planned,
      previous: const {},
      now: now,
    );
    expect(error, isNull);
    expect(gateway.pending, hasLength(7));

    (state, error) = await syncNotifications(
      gateway,
      planned: planned,
      previous: state,
      now: now,
    );
    expect(gateway.scheduled, 7);

    (state, error) = await syncNotifications(
      gateway,
      planned: const [],
      previous: state,
      now: now,
    );
    expect(gateway.pending, isEmpty);
    expect(state, isEmpty);
  });

  test('vakti geçen ama henüz çalmayan bildirim iptal edilmez', () async {
    final gateway = FakeGateway();
    final reminder = fixed(DateTime(2027, 1, 2, 10, 30));
    final (state, _) = await syncNotifications(
      gateway,
      planned: planNotifications([reminder], now),
      previous: const {},
      now: now,
    );
    final later = DateTime(2027, 1, 2, 10, 33);
    await syncNotifications(
      gateway,
      planned: planNotifications([reminder], later),
      previous: state,
      now: later,
    );
    expect(gateway.pending, hasLength(1));
    expect(gateway.scheduled, 1);
  });

  test('web saat izleyicisi yalnız aralıktakileri verir', () {
    List<PlannedNotification> due(DateTime from, DateTime to) =>
        dueBetween([variable], from, to);
    expect(due(DateTime(2027, 1, 2, 17), DateTime(2027, 1, 2, 17, 59)), isEmpty);
    expect(due(DateTime(2027, 1, 2, 17, 59), DateTime(2027, 1, 2, 18)),
        hasLength(1));
    expect(due(DateTime(2027, 1, 4, 8, 59), DateTime(2027, 1, 4, 9, 0, 10)),
        hasLength(1));
  });

  test('eski iş çıkışı hatırlatması bir kez taşınır', () async {
    final repository = InMemoryHomeRepository();
    final session = await repository.createHome('Mert');
    final scheduler = OldReminderScheduler();
    Future<List<Reminder>> saved() => repository
        .watchReminders(session.homeId, session.member.id)
        .first;

    await moveWorkReminder(scheduler, repository, session, await saved());
    await moveWorkReminder(scheduler, repository, session, await saved());

    final reminder = (await saved()).single;
    expect(reminder.title, 'İş çıkışı');
    expect(reminder.schedule, 'Pzt, Cum 18:00');
    expect(scheduler.old, isNull);
  });
}
