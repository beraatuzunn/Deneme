import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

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

  WorkReminder copyWith({bool? isOn, int? hour, int? minute, Set<int>? days}) =>
      WorkReminder(
        isOn: isOn ?? this.isOn,
        hour: hour ?? this.hour,
        minute: minute ?? this.minute,
        days: days ?? this.days,
      );
}

/// [now] sonrasındaki ilk [weekday] günü, verilen saatte.
DateTime nextWeekdayTime(DateTime now, int weekday, int hour, int minute) {
  var date = DateTime(now.year, now.month, now.day, hour, minute);
  while (date.weekday != weekday || !date.isAfter(now)) {
    date = DateTime(date.year, date.month, date.day + 1, hour, minute);
  }
  return date;
}

class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _prefs = SharedPreferencesAsync();

  Future<WorkReminder> load() async {
    final days = await _prefs.getStringList('reminderDays');
    return WorkReminder(
      isOn: await _prefs.getBool('reminderOn') ?? false,
      hour: await _prefs.getInt('reminderHour') ?? 18,
      minute: await _prefs.getInt('reminderMinute') ?? 0,
      days: days?.map(int.parse).toSet() ?? const {1, 2, 3, 4, 5},
    );
  }

  /// false dönerse bildirim izni verilmemiştir.
  Future<bool> save(WorkReminder reminder) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    if (reminder.isOn) {
      final allowed = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
      if (allowed == false) return false;
    }
    for (var day = 1; day <= 7; day++) {
      await _plugin.cancel(id: day);
    }
    if (reminder.isOn) {
      for (final day in reminder.days) {
        final next = nextWeekdayTime(
          DateTime.now(),
          day,
          reminder.hour,
          reminder.minute,
        );
        await _plugin.zonedSchedule(
          id: day,
          title: 'İş çıkışı',
          body: 'Eve dönmeden market listesine bak.',
          // tz.local, veritabanı yüklenmeden okunamaz; UTC'de an aynıdır.
          scheduledDate: tz.TZDateTime.from(next, tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'work_reminder',
              'İş çıkışı hatırlatması',
              importance: Importance.high,
              priority: Priority.high,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        );
      }
    }
    await _prefs.setBool('reminderOn', reminder.isOn);
    await _prefs.setInt('reminderHour', reminder.hour);
    await _prefs.setInt('reminderMinute', reminder.minute);
    await _prefs.setStringList('reminderDays', [
      for (final day in reminder.days) '$day',
    ]);
    return true;
  }
}
