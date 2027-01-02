import 'package:evsepeti/data/shopping_list.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('listeler tarihe göre gruplanır', () {
    final now = DateTime(2027, 1, 5, 15);
    String group(int day) =>
        ShoppingList(id: 'a', title: 'a', date: DateTime(2027, 1, day))
            .group(now);
    expect([4, 5, 6, 10, 11].map(group), [
      'Geçmiş',
      'Bugün',
      'Yarın',
      'Bu Hafta',
      'Daha sonra',
    ]);
  });
}
