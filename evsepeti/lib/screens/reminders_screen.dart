import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models.dart';
import '../reminders/reminder.dart';
import '../reminders/reminder_scheduler.dart';
import '../state/providers.dart';
import '../widgets/empty_state.dart';
import 'reminder_form_screen.dart';

/// Düğmeye basılınca çağrılır; izin yoksa nedenini yazar.
Future<void> askNotificationPermission(
  ScaffoldMessengerState messenger,
  ReminderScheduler scheduler,
) async {
  String? error;
  try {
    if (!await scheduler.requestPermission()) {
      error = 'Bildirim izni kapalı. Ayarlardan aç.';
    }
  } catch (e) {
    error = 'Bildirim izni alınamadı: $e';
  }
  if (error != null) {
    messenger.showSnackBar(SnackBar(content: Text(error)));
  }
}

/// "Bildirimlerim": listeleme, açıp kapatma, düzenleme, silme.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  void _open(BuildContext context, [Reminder? reminder]) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ReminderFormScreen(reminder: reminder),
      ),
    );
  }

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    Session session,
    Reminder reminder,
    bool isOn,
  ) async {
    final repository = ref.read(homeRepositoryProvider);
    if (isOn) {
      await askNotificationPermission(
        ScaffoldMessenger.of(context),
        ref.read(reminderSchedulerProvider),
      );
    }
    await repository.saveReminder(session.homeId, reminder.withOn(isOn));
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    Session session,
    Reminder reminder,
  ) async {
    final repository = ref.read(homeRepositoryProvider);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('"${reminder.title}" silinsin mi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await repository.deleteReminder(session.homeId, reminder.id);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session == null) return const Scaffold();
    final now = DateTime.now();
    final body = switch (ref.watch(remindersProvider)) {
      AsyncData(:final value) when value.isEmpty => const EmptyState(
        icon: Icons.notifications_none,
        title: 'Henüz hatırlatıcı yok',
        message: 'Bir kez ya da tekrar eden hatırlatıcı kur.',
      ),
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 88),
        children: [
          // Vakti geçenler altta.
          for (final reminder in [
            ...value.where((r) => !r.isFinished(now)),
            ...value.where((r) => r.isFinished(now)),
          ])
            Card(
              key: ValueKey(reminder.id),
              child: ListTile(
                onTap: () => _open(context, reminder),
                title: Text(reminder.title),
                subtitle: Text(
                  [
                    reminder.schedule,
                    if (reminder.isFinished(now)) 'Geçti',
                  ].join(' · '),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: reminder.isOn,
                      onChanged: (isOn) =>
                          _toggle(context, ref, session, reminder, isOn),
                    ),
                    IconButton(
                      tooltip: 'Hatırlatıcıyı sil',
                      onPressed: () =>
                          _delete(context, ref, session, reminder),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      AsyncError() => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Hatırlatıcılar yüklenemedi. İnterneti ve Firestore kurallarını '
            'kontrol et.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimlerim')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newReminder',
        onPressed: () => _open(context),
        icon: const Icon(Icons.add_alert_outlined),
        label: const Text('Yeni hatırlatıcı'),
      ),
      body: Column(
        children: [
          if (kIsWeb)
            ListTile(
              title: const Text(
                'Web\'de bildirim yalnızca bu sekme açıkken gelir.',
              ),
              trailing: TextButton(
                onPressed: () => askNotificationPermission(
                  ScaffoldMessenger.of(context),
                  ref.read(reminderSchedulerProvider),
                ),
                child: const Text('İzin ver'),
              ),
            ),
          Expanded(child: body),
        ],
      ),
    );
  }
}
