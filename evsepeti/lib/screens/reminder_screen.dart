import 'package:flutter/material.dart';

import '../notifications/work_reminder.dart';

class ReminderScreen extends StatefulWidget {
  const ReminderScreen({super.key});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  static const _dayNames = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

  final _service = ReminderService();
  WorkReminder? _reminder;

  @override
  void initState() {
    super.initState();
    _service.load().then((value) {
      if (mounted) setState(() => _reminder = value);
    });
  }

  Future<void> _apply(WorkReminder next) async {
    final messenger = ScaffoldMessenger.of(context);
    String? error;
    try {
      if (!await _service.save(next)) {
        error = 'Bildirim izni kapalı. Telefon ayarlarından aç.';
      }
    } catch (e) {
      error = 'Hatırlatma kurulamadı: $e';
    }
    if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    } else if (mounted) {
      setState(() => _reminder = next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reminder = _reminder;
    return Scaffold(
      appBar: AppBar(title: const Text('Bildirimler')),
      body: reminder == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                SwitchListTile(
                  title: const Text('İş çıkışı hatırlatması'),
                  value: reminder.isOn,
                  onChanged: (value) => _apply(reminder.copyWith(isOn: value)),
                ),
                ListTile(
                  title: const Text('İş çıkış saati'),
                  trailing: Text(
                    TimeOfDay(
                      hour: reminder.hour,
                      minute: reminder.minute,
                    ).format(context),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: TimeOfDay(
                        hour: reminder.hour,
                        minute: reminder.minute,
                      ),
                    );
                    if (time == null || !mounted) return;
                    await _apply(
                      reminder.copyWith(hour: time.hour, minute: time.minute),
                    );
                  },
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(_dayNames[day - 1]),
                        selected: reminder.days.contains(day),
                        onSelected: (selected) => _apply(
                          reminder.copyWith(
                            days: selected
                                ? {...reminder.days, day}
                                : reminder.days.difference({day}),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
