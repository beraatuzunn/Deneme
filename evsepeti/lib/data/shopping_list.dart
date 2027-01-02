enum ListStatus {
  aktif('Aktif'),
  tamamlandi('Tamamlandı'),
  arsiv('Arşiv');

  const ListStatus(this.label);
  final String label;
}

const listGroups = ['Bugün', 'Yarın', 'Bu Hafta', 'Daha sonra', 'Geçmiş', 'Arşiv'];

class ShoppingList {
  const ShoppingList({
    required this.id,
    required this.title,
    required this.date,
    this.status = ListStatus.aktif,
  });

  static const defaultId = 'varsayilan';

  /// En üstte sabit; belgesi yoktur, her evde vardır.
  static final standard = ShoppingList(
    id: defaultId,
    title: 'Varsayılan liste',
    date: DateTime(2000),
  );

  final String id;
  final String title;
  final DateTime date;
  final ListStatus status;

  int _daysFrom(DateTime now) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;

  /// Fiş bu listedeki ürünleri işaretleyebilir mi?
  bool isDue(DateTime now) => status == ListStatus.aktif && _daysFrom(now) <= 0;

  String group(DateTime now) {
    final days = _daysFrom(now);
    if (status == ListStatus.arsiv) return 'Arşiv';
    if (status == ListStatus.tamamlandi || days < 0) return 'Geçmiş';
    if (days == 0) return 'Bugün';
    if (days == 1) return 'Yarın';
    return days <= 7 - now.weekday ? 'Bu Hafta' : 'Daha sonra';
  }
}
