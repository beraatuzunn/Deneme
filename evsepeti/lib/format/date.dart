/// 31.12.2026
String formatDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}.'
    '${date.month.toString().padLeft(2, '0')}.${date.year}';

/// Takvim ayına göre: "Bu ay", "Geçen ay", "3 ay önce".
String monthsAgo(DateTime date, DateTime now) {
  final months = (now.year - date.year) * 12 + now.month - date.month;
  if (months <= 0) return 'Bu ay';
  if (months == 1) return 'Geçen ay';
  if (months < 12) return '$months ay önce';
  return '${months ~/ 12} yıl önce';
}

const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];

/// "Aralık 2026"
String formatMonth(DateTime date) => '${_months[date.month - 1]} ${date.year}';
