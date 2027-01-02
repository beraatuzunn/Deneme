import 'reminder.dart';

enum Repeat { once, daily, weekly }

/// Cihazda kurulacak tek bir bildirim.
class PlannedNotification {
  const PlannedNotification({
    required this.id,
    required this.title,
    required this.at,
    required this.repeat,
  });

  final int id;
  final String title;

  /// Tek seferlikte zamanın kendisi, tekrarda sıradaki zaman.
  final DateTime at;
  final Repeat repeat;

  bool isPast(DateTime now) => repeat == Repeat.once && !at.isAfter(now);

  /// Değişmediyse bildirim yeniden kurulmaz.
  String get signature {
    final when = switch (repeat) {
      Repeat.once => '${at.millisecondsSinceEpoch}',
      Repeat.daily => '${at.hour}:${at.minute}',
      Repeat.weekly => '${at.weekday}-${at.hour}:${at.minute}',
    };
    return '${repeat.name}|$when|$title';
  }
}

/// Aynı anahtar her çalıştırmada aynı kimliği verir.
int notificationId(String key) {
  var hash = 0;
  for (final unit in key.codeUnits) {
    hash = (hash * 31 + unit) % 0x7fffffff;
  }
  // 1..7 eski "iş çıkışı" hatırlatmasınındır.
  return 100 + hash % (0x7fffffff - 100);
}

/// [now] sonrasındaki ilk [weekday] günü, verilen saatte.
DateTime nextWeekdayTime(DateTime now, int weekday, int hour, int minute) {
  var date = DateTime(now.year, now.month, now.day, hour, minute);
  while (date.weekday != weekday || !date.isAfter(now)) {
    date = DateTime(date.year, date.month, date.day + 1, hour, minute);
  }
  return date;
}

/// [now] sonrasındaki ilk verilen saat.
DateTime nextDailyTime(DateTime now, int hour, int minute) {
  final today = DateTime(now.year, now.month, now.day, hour, minute);
  if (today.isAfter(now)) return today;
  return DateTime(now.year, now.month, now.day + 1, hour, minute);
}

/// Açık hatırlatıcıların bütün bildirimleri; geçmiş tek seferlikler dahil.
List<PlannedNotification> planNotifications(
  Iterable<Reminder> reminders,
  DateTime now,
) {
  final planned = <int, PlannedNotification>{};
  void add(Reminder reminder, String slot, DateTime at, Repeat repeat) {
    final id = notificationId('${reminder.id}|$slot');
    planned[id] = PlannedNotification(
      id: id,
      title: reminder.title,
      at: at,
      repeat: repeat,
    );
  }

  for (final reminder in reminders) {
    if (!reminder.isOn) continue;
    for (final at in reminder.moments) {
      add(reminder, 't${at.millisecondsSinceEpoch}', at, Repeat.once);
    }
    final recurrence = reminder.repeat;
    if (recurrence == null) continue;
    final Recurrence(:rule, :hour, :minute) = recurrence;
    if (rule == RepeatRule.herGun) {
      add(reminder, 'd', nextDailyTime(now, hour, minute), Repeat.daily);
    } else {
      for (final day in recurrence.weekdays) {
        final at = nextWeekdayTime(now, day, hour, minute);
        add(reminder, 'w$day', at, Repeat.weekly);
      }
    }
  }
  return planned.values.toList();
}

/// ([from], [to]] aralığında vakti gelenler (web'deki saat izleyicisi).
List<PlannedNotification> dueBetween(
  Iterable<Reminder> reminders,
  DateTime from,
  DateTime to,
) => [
  for (final n in planNotifications(reminders, from))
    if (n.at.isAfter(from) && !n.at.isAfter(to)) n,
];
