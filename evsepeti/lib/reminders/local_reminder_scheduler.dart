import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../notifications/work_reminder.dart';
import 'reminder.dart';
import 'reminder_plan.dart';
import 'reminder_scheduler.dart';
import 'reminder_sync.dart';

const _body = 'EvSepeti hatırlatması';
// Her satır "kimlik|imza".
const _scheduledKey = 'scheduledReminders';

/// Telefonda yerel bildirim kurar. Web'de tarayıcı ileri tarihli bildirim
/// desteklemediği için yalnız sekme açıkken saati izleyip gösterir.
class LocalReminderScheduler implements ReminderScheduler, NotificationGateway {
  final _plugin = FlutterLocalNotificationsPlugin();
  final _prefs = SharedPreferencesAsync();
  Future<void>? _ready;
  Future<void> _queue = Future.value();

  var _webReminders = const <Reminder>[];
  var _lastTick = DateTime.now();
  Timer? _ticker;

  Future<void> _init() async {
    try {
      await (_ready ??= _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          // İzin açılışta değil, hatırlatıcı kaydedilirken istenir.
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      ));
    } catch (_) {
      _ready = null;
      rethrow;
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    if (kIsWeb) return _requestWebPermission();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? true;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        true;
  }

  Future<bool> _requestWebPermission() async {
    final web = _plugin
        .resolvePlatformSpecificImplementation<
          WebFlutterLocalNotificationsPlugin
        >();
    if (web == null) return false;
    if (web.permissionStatus != WebNotificationPermission.granted) {
      await web.requestNotificationsPermission();
    }
    return web.permissionStatus == WebNotificationPermission.granted;
  }

  @override
  Future<void> sync(List<Reminder> reminders) {
    // Art arda gelen değişiklikler sırayla işlenir.
    final run = _queue.then((_) => _sync(reminders));
    _queue = run.catchError((Object _) {});
    return run;
  }

  Future<void> _sync(List<Reminder> reminders) async {
    await _init();
    if (kIsWeb) {
      _watchClock(reminders);
      return;
    }
    final previous = <int, String>{};
    for (final line
        in await _prefs.getStringList(_scheduledKey) ?? const <String>[]) {
      final split = line.indexOf('|');
      previous[int.parse(line.substring(0, split))] = line.substring(split + 1);
    }
    final now = DateTime.now();
    final (next, error) = await syncNotifications(
      this,
      planned: planNotifications(reminders, now),
      previous: previous,
      now: now,
    );
    await _prefs.setStringList(_scheduledKey, [
      for (final MapEntry(:key, :value) in next.entries) '$key|$value',
    ]);
    if (error != null) throw error;
  }

  void _watchClock(List<Reminder> reminders) {
    _webReminders = reminders;
    if (reminders.isEmpty) {
      _ticker?.cancel();
      _ticker = null;
    } else if (_ticker == null) {
      _lastTick = DateTime.now();
      _ticker = Timer.periodic(const Duration(seconds: 20), (_) => _tick());
    }
  }

  Future<void> _tick() async {
    final from = _lastTick;
    final now = DateTime.now();
    _lastTick = now;
    for (final n in dueBetween(_webReminders, from, now)) {
      try {
        await _plugin.show(id: n.id, title: n.title, body: _body);
      } catch (e) {
        debugPrint('Bildirim gösterilemedi: $e');
      }
    }
  }

  @override
  Future<Set<int>> pendingIds() async => {
    for (final request in await _plugin.pendingNotificationRequests())
      request.id,
  };

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> schedule(PlannedNotification notification) =>
      _plugin.zonedSchedule(
        id: notification.id,
        title: notification.title,
        body: _body,
        // tz.local, veritabanı yüklenmeden okunamaz; UTC'de an aynıdır.
        scheduledDate: tz.TZDateTime.from(notification.at, tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'reminders',
            'Hatırlatıcılar',
            importance: Importance.high,
            priority: Priority.high,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: switch (notification.repeat) {
          Repeat.once => null,
          Repeat.daily => DateTimeComponents.time,
          Repeat.weekly => DateTimeComponents.dayOfWeekAndTime,
        },
      );

  @override
  Future<WorkReminder?> oldWorkReminder() async {
    if (kIsWeb || !(await _prefs.getBool('reminderOn') ?? false)) return null;
    final days = await _prefs.getStringList('reminderDays');
    return WorkReminder(
      isOn: true,
      hour: await _prefs.getInt('reminderHour') ?? 18,
      minute: await _prefs.getInt('reminderMinute') ?? 0,
      days: days?.map(int.parse).toSet() ?? const {1, 2, 3, 4, 5},
    );
  }

  @override
  Future<void> removeOldWorkReminder() async {
    await _init();
    for (var day = 1; day <= 7; day++) {
      await _plugin.cancel(id: day);
    }
    await _prefs.setBool('reminderOn', false);
  }
}
