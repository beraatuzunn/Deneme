import 'package:evsepeti/data/home_repository.dart';
import 'package:evsepeti/data/in_memory_home_repository.dart';
import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/format/money.dart';
import 'package:evsepeti/products/aisle.dart';
import 'package:evsepeti/products/unit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('süresi dolan davet kodu reddedilir', () async {
    var now = DateTime(2026, 12, 31, 12);
    final repository = InMemoryHomeRepository(now: () => now);
    final session = await repository.createHome('Mert');
    final invite = await repository.createInvite(session.homeId);

    now = now.add(InMemoryHomeRepository.inviteLifetime);

    await expectLater(
      repository.joinHome('Ayşe', invite.code),
      throwsA(isA<InviteException>()),
    );
  });

  test('işaretlenme zamanı yazılır ve geri alınca silinir', () async {
    final now = DateTime(2027, 1, 1, 12);
    final repository = InMemoryHomeRepository(now: () => now);
    final session = await repository.createHome('Mert');
    final homeId = session.homeId;
    await repository.addItem(
      homeId,
      name: 'Süt',
      addedBy: session.member,
    );
    final id = (await repository.watchItems(homeId).first).single.id;

    await repository.setChecked(homeId, id, true);
    expect((await repository.watchItems(homeId).first).single.checkedAt, now);

    await repository.setChecked(homeId, id, false);
    expect((await repository.watchItems(homeId).first).single.checkedAt, isNull);
  });

  test('fişte seçilen reyon listedeki aynı ürüne yazılır', () async {
    final repository = InMemoryHomeRepository();
    final session = await repository.createHome('Mert');
    final homeId = session.homeId;
    await repository.addItem(
      homeId,
      name: 'Pril',
      addedBy: session.member,
    );

    await repository.saveReceipt(
      homeId,
      Receipt(
        market: 'BİM',
        date: DateTime(2027),
        paidBy: session.member,
        totalKurus: 8000,
        entries: const [
          ReceiptEntry(
            name: 'Pril',
            rawName: '',
            totalKurus: 8000,
            category: Aisle.temizlik,
          ),
        ],
      ),
    );

    final item = (await repository.watchItems(homeId).first).single;
    expect(item.category, Aisle.temizlik);
    expect(item.isChecked, isTrue);
  });

  test('miktar ve fiyat yazılır, fiyat silinebilir', () async {
    final repository = InMemoryHomeRepository();
    final session = await repository.createHome('Mert');
    final homeId = session.homeId;
    await repository.addItem(homeId, name: 'Kaşar', addedBy: session.member);
    final id = (await repository.watchItems(homeId).first).single.id;

    await repository.setAmount(
      homeId,
      id,
      quantity: 500,
      unit: Unit.g,
      unitPriceKurus: 24000,
    );
    var item = (await repository.watchItems(homeId).first).single;
    expect(item.amountLabel, '500 g');
    expect(item.estimateKurus, 12000);

    await repository.setAmount(homeId, id, quantity: 1, unit: Unit.kg);
    item = (await repository.watchItems(homeId).first).single;
    expect(item.amountLabel, '1 kg');
    expect(item.estimateKurus, isNull);
  });

  test('kuruş Türkçe biçimde yazılır', () {
    expect(formatKurus(520000), '5.200,00 TL');
    expect(formatKurus(24000), '240,00 TL');
    expect(formatKurus(-5), '-0,05 TL');
  });

  test('yazılan tutar kuruşa çevrilir', () {
    expect(parseKurus('5.200,00'), 520000);
    expect(parseKurus('42,5'), 4250);
    expect(parseKurus('42.50'), 4250);
    expect(parseKurus('1.234'), 123400);
    expect(parseKurus('-5'), isNull);
    expect(parseKurus(''), isNull);
  });
}
