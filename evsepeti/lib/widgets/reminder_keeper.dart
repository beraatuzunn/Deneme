import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/home_repository.dart';
import '../reminders/move_work_reminder.dart';
import '../reminders/reminder.dart';
import '../state/auth.dart';
import '../state/providers.dart';

/// Cihazdaki bildirimleri hatırlatıcılarla eşit tutar. Navigator'ın üstünde
/// durur; hangi ekran açık olursa olsun çalışır.
class ReminderKeeper extends ConsumerStatefulWidget {
  const ReminderKeeper({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderKeeper> createState() => _ReminderKeeperState();
}

class _ReminderKeeperState extends ConsumerState<ReminderKeeper> {
  var _started = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(deviceRemindersProvider, (_, next) {
      if (next != null) _apply(next);
    }, fireImmediately: true);
    // Evden çıkınca o evin bildirimleri silinir.
    ref.listenManual(sessionProvider, (previous, next) {
      if (previous != null && next == null) _apply(const []);
    });
  }

  Future<void> _apply(List<Reminder> reminders) async {
    await Future<void>.value(); // initState bitmeden context okunmasın.
    if (!mounted) return;
    final scheduler = ref.read(reminderSchedulerProvider);
    final repository = ref.read(homeRepositoryProvider);
    final session = ref.read(accountProvider) == null
        ? null
        : ref.read(sessionProvider);
    // Evin ilk verisi: eski hatırlatma taşınır, izin bir kez sorulur.
    final first = session != null && !_started ? session : null;
    if (first != null) _started = true;
    // Yeniden kurulan uygulamada izin sorulmamış olur. Web düğme ister.
    final now = DateTime.now();
    final ask =
        first != null &&
        !kIsWeb &&
        reminders.any((r) => r.isOn && !r.isFinished(now));
    try {
      // Eşitleme ilk sırada başlar: çağrı sırası korunur.
      await Future.wait<void>([
        scheduler.sync(reminders),
        if (first != null)
          moveWorkReminder(scheduler, repository, first, reminders),
        if (ask) scheduler.requestPermission(),
      ]);
    } catch (e) {
      if (!mounted) return;
      final reason = e is InviteException ? e.message : '$e';
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Bildirim kurulamadı: $reason')));
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
