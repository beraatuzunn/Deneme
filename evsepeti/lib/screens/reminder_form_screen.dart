import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format/date.dart';
import '../reminders/reminder.dart';
import '../state/providers.dart';
import 'reminders_screen.dart';

/// Yeni hatırlatıcı ya da [reminder] düzenleme.
class ReminderFormScreen extends ConsumerStatefulWidget {
  const ReminderFormScreen({super.key, this.reminder});

  final Reminder? reminder;

  @override
  ConsumerState<ReminderFormScreen> createState() => _ReminderFormScreenState();
}

class _ReminderFormScreenState extends ConsumerState<ReminderFormScreen> {
  late final _title = TextEditingController(text: widget.reminder?.title ?? '');
  late ReminderType _type = widget.reminder?.type ?? ReminderType.sabit;
  late DateTime _at = widget.reminder?.scheduledAt ?? _nextHour();
  late List<DateTime> _times = [...?widget.reminder?.times]..sort();
  late RepeatRule? _rule = widget.reminder?.recurrence?.rule;
  late TimeOfDay _repeatTime = TimeOfDay(
    hour: widget.reminder?.recurrence?.hour ?? 18,
    minute: widget.reminder?.recurrence?.minute ?? 0,
  );
  late Set<int> _days = {...?widget.reminder?.recurrence?.days};
  var _saving = false;

  static DateTime _nextHour() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  static String _timeText(DateTime at) => formatTime(at.hour, at.minute);

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<DateTime?> _pickDate(DateTime initial) {
    final today = DateUtils.dateOnly(DateTime.now());
    return showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: DateTime(2100),
    );
  }

  Future<TimeOfDay?> _pickTime(TimeOfDay initial) =>
      showTimePicker(context: context, initialTime: initial);

  Future<void> _addTime() async {
    final initial = _nextHour();
    final date = await _pickDate(initial);
    if (date == null || !mounted) return;
    final time = await _pickTime(TimeOfDay.fromDateTime(initial));
    if (time == null || !mounted) return;
    final at = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (!at.isAfter(DateTime.now())) {
      _say('Geçmiş bir zaman seçtin.');
      return;
    }
    setState(() => _times = ({..._times, at}.toList()..sort()));
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  String? _problem(DateTime now) {
    if (_type == ReminderType.sabit) {
      return _at.isAfter(now) ? null : 'Geçmiş bir zaman seçtin.';
    }
    if (_rule == RepeatRule.haftalik && _days.isEmpty) {
      return 'En az bir gün seç.';
    }
    if (_rule == null && !_times.any((at) => at.isAfter(now))) {
      return 'İleri bir zaman ekle ya da tekrar seç.';
    }
    return null;
  }

  Future<void> _save() async {
    final session = ref.read(sessionProvider);
    if (session == null) return;
    final now = DateTime.now();
    final problem = _problem(now);
    if (problem != null) {
      _say(problem);
      return;
    }
    setState(() => _saving = true);
    final repository = ref.read(homeRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final title = _title.text.trim();
    final isFixed = _type == ReminderType.sabit;
    final rule = _rule;
    final reminder = Reminder(
      id: widget.reminder?.id ?? '',
      title: title.isEmpty ? 'Hatırlatma' : title,
      createdBy: session.member.id,
      type: _type,
      scheduledAt: isFixed ? _at : null,
      // Vakti geçen zaman noktaları kayıtta tutulmaz.
      times: isFixed
          ? const []
          : [
              for (final at in _times)
                if (at.isAfter(now)) at,
            ],
      recurrence: isFixed || rule == null
          ? null
          : Recurrence(
              rule: rule,
              hour: _repeatTime.hour,
              minute: _repeatTime.minute,
              days: rule == RepeatRule.haftalik ? _days : const {},
            ),
    );
    await askNotificationPermission(messenger, scheduler);
    await repository.saveReminder(session.homeId, reminder);
    if (mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final heading = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.reminder == null
              ? 'Yeni hatırlatıcı'
              : 'Hatırlatıcıyı düzenle',
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('reminderTitle'),
              controller: _title,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Ne hatırlatılsın?',
                hintText: 'Market listesine bak',
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<ReminderType>(
              segments: [
                for (final type in ReminderType.values)
                  ButtonSegment(value: type, label: Text(type.label)),
              ],
              selected: {_type},
              onSelectionChanged: (selected) =>
                  setState(() => _type = selected.single),
            ),
            const SizedBox(height: 16),
            if (_type == ReminderType.sabit) ...[
              ListTile(
                leading: const Icon(Icons.event),
                title: const Text('Tarih'),
                trailing: Text(formatDate(_at)),
                onTap: () async {
                  final date = await _pickDate(_at);
                  if (date == null || !mounted) return;
                  setState(
                    () => _at = DateTime(
                      date.year,
                      date.month,
                      date.day,
                      _at.hour,
                      _at.minute,
                    ),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.schedule),
                title: const Text('Saat'),
                trailing: Text(_timeText(_at)),
                onTap: () async {
                  final time = await _pickTime(TimeOfDay.fromDateTime(_at));
                  if (time == null || !mounted) return;
                  setState(
                    () => _at = DateTime(
                      _at.year,
                      _at.month,
                      _at.day,
                      time.hour,
                      time.minute,
                    ),
                  );
                },
              ),
            ] else ...[
              Text('Zamanlar', style: heading),
              for (final at in _times)
                ListTile(
                  title: Text('${formatDate(at)} ${_timeText(at)}'),
                  trailing: IconButton(
                    tooltip: 'Zamanı sil',
                    onPressed: () => setState(() => _times.remove(at)),
                    icon: const Icon(Icons.close),
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _addTime,
                  icon: const Icon(Icons.add),
                  label: const Text('Zaman ekle'),
                ),
              ),
              const SizedBox(height: 8),
              Text('Tekrar', style: heading),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Yok'),
                    selected: _rule == null,
                    onSelected: (_) => setState(() => _rule = null),
                  ),
                  for (final rule in RepeatRule.values)
                    ChoiceChip(
                      label: Text(rule.label),
                      selected: _rule == rule,
                      onSelected: (_) => setState(() {
                        _rule = rule;
                        if (rule == RepeatRule.haftalik && _days.isEmpty) {
                          _days = {DateTime.now().weekday};
                        }
                      }),
                    ),
                ],
              ),
              if (_rule == RepeatRule.haftalik)
                Wrap(
                  spacing: 8,
                  children: [
                    for (var day = 1; day <= 7; day++)
                      FilterChip(
                        label: Text(dayNames[day - 1]),
                        selected: _days.contains(day),
                        onSelected: (selected) => setState(
                          () => _days = selected
                              ? {..._days, day}
                              : _days.difference({day}),
                        ),
                      ),
                  ],
                ),
              if (_rule != null)
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: const Text('Tekrar saati'),
                  trailing: Text(
                    formatTime(_repeatTime.hour, _repeatTime.minute),
                  ),
                  onTap: () async {
                    final time = await _pickTime(_repeatTime);
                    if (time == null || !mounted) return;
                    setState(() => _repeatTime = time);
                  },
                ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: const Text('Kaydet'),
            ),
          ],
        ),
      ),
    );
  }
}
