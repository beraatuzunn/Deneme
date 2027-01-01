import 'package:evsepeti/data/home_repository.dart';
import 'package:evsepeti/data/in_memory_home_repository.dart';
import 'package:evsepeti/format/money.dart';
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
