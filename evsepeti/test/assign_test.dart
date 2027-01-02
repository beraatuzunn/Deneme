import 'package:evsepeti/data/home_repository.dart';
import 'package:evsepeti/data/in_memory_home_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('yalnız ev üyesine atanır ve atama kaldırılır', () async {
    final repo = InMemoryHomeRepository();
    final session = await repo.createHome('Ayşe');
    final home = session.homeId;
    await repo.addItem(home,'varsayilan', name: 'Süt', addedBy: session.member);
    var item = (await repo.watchItems(home, 'varsayilan').first).single;

    await repo.setAssignee(home,'varsayilan', item.id, session.member.id);
    await repo.setChecked(home,'varsayilan', item.id, true);
    item = (await repo.watchItems(home, 'varsayilan').first).single;
    expect(item.assignedTo, session.member.id);

    await expectLater(
      repo.setAssignee(home,'varsayilan', item.id, 'yabanci'),
      throwsA(isA<InviteException>()),
    );

    await repo.setAssignee(home,'varsayilan', item.id, null);
    item = (await repo.watchItems(home, 'varsayilan').first).single;
    expect(item.assignedTo, isNull);
  });
}
