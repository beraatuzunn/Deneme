import '../format/date.dart';

/// Bir kez (sabit) ya da birden çok / tekrarlayan (değişken).
enum ReminderType {
  sabit('Sabit'),
  degisken('Değişken');

  const ReminderType(this.label);
  final String label;
}

enum RepeatRule {
  herGun('her_gun', 'Her gün'),
  haftaIci('hafta_ici', 'Hafta içi'),
  haftalik('haftalik', 'Haftalık');

  const RepeatRule(this.code, this.label);

  /// Firestore'daki değer.
  final String code;
  final String label;

  static RepeatRule? fromCode(Object? code) {
    for (final rule in values) {
      if (rule.code == code) return rule;
    }
    return null;
  }
}

/// 1 = Pazartesi ... 7 = Pazar.
const dayNames = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'];

/// "08:05"
String formatTime(int hour, int minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// "HH:mm"; okunamazsa null.
(int, int)? parseTime(Object? text) {
  if (text is! String) return null;
  final parts = text.split(':');
  if (parts.length != 2) return null;
  final hour = int.tryParse(parts[0]);
  final minute = int.tryParse(parts[1]);
  if (hour == null || minute == null) return null;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return (hour, minute);
}

class Recurrence {
  const Recurrence({
    required this.rule,
    required this.hour,
    required this.minute,
    this.days = const {},
  });

  final RepeatRule rule;
  final int hour;
  final int minute;

  /// Yalnız [RepeatRule.haftalik] için.
  final Set<int> days;

  Set<int> get weekdays => switch (rule) {
    RepeatRule.herGun => const {1, 2, 3, 4, 5, 6, 7},
    RepeatRule.haftaIci => const {1, 2, 3, 4, 5},
    RepeatRule.haftalik => days,
  };

  /// "Hafta içi 18:00", haftalıkta "Pzt, Cum 18:00".
  String get label {
    final time = formatTime(hour, minute);
    if (rule != RepeatRule.haftalik) return '${rule.label} $time';
    final names = (days.toList()..sort()).map((day) => dayNames[day - 1]);
    return '${names.join(', ')} $time';
  }
}

class Reminder {
  const Reminder({
    required this.id,
    required this.title,
    required this.createdBy,
    required this.type,
    this.scheduledAt,
    this.times = const [],
    this.recurrence,
    this.isOn = true,
  });

  /// Boşsa henüz kaydedilmemiştir.
  final String id;
  final String title;
  final String createdBy;
  final ReminderType type;

  /// Sabit hatırlatıcının zamanı.
  final DateTime? scheduledAt;

  /// Değişken hatırlatıcının zaman noktaları.
  final List<DateTime> times;

  /// Değişken hatırlatıcının tekrar kuralı.
  final Recurrence? recurrence;
  final bool isOn;

  /// Türe göre geçerli tek seferlik zamanlar, sıralı.
  List<DateTime> get moments {
    if (type == ReminderType.degisken) return [...times]..sort();
    final at = scheduledAt;
    return [if (at != null) at];
  }

  Recurrence? get repeat =>
      type == ReminderType.degisken ? recurrence : null;

  /// Bir daha çalmayacak mı?
  bool isFinished(DateTime now) =>
      repeat == null && !moments.any((at) => at.isAfter(now));

  /// "02.01.2027 18:00 · Her gün 09:00"
  String get schedule => [
    for (final at in moments)
      '${formatDate(at)} ${formatTime(at.hour, at.minute)}',
    if (repeat case final rule?) rule.label,
  ].join(' · ');

  Reminder withOn(bool value) => Reminder(
    id: id,
    title: title,
    createdBy: createdBy,
    type: type,
    scheduledAt: scheduledAt,
    times: times,
    recurrence: recurrence,
    isOn: value,
  );
}
