import 'package:evsepeti/auth/auth_repository.dart';
import 'package:evsepeti/state/auth.dart';
import 'package:evsepeti/app.dart';
import 'package:evsepeti/data/in_memory_home_repository.dart';
import 'package:evsepeti/data/models.dart';
import 'package:evsepeti/receipt/receipt_reader.dart';
import 'package:evsepeti/screens/home_shell.dart';
import 'package:evsepeti/state/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeReader implements ReceiptReader {
  _FakeReader(this.rows);

  final List<String> rows;

  @override
  Future<String?> pickImage({required bool fromCamera}) async => 'fis.jpg';

  @override
  Future<List<String>> readRows(String imagePath) async => rows;
}

Future<InMemoryHomeRepository> startApp(
  WidgetTester tester,
  List<String> receiptRows,
) async {
  final repository = InMemoryHomeRepository();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAccountProvider.overrideWithValue(
          const Account(name: 'Ayşe', email: 'ayse@ornek.com'),
        ),
        homeRepositoryProvider.overrideWithValue(repository),
        receiptReaderProvider.overrideWithValue(_FakeReader(receiptRows)),
      ],
      child: const EvSepetiApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('userName')), 'Ayşe');
  await tapAndSettle(tester, find.text('Ev oluştur'));
  await tapAndSettle(tester, find.text('Varsayılan liste'));
  return repository;
}

Future<void> scan(WidgetTester tester) async {
  await tapAndSettle(tester, find.text('Fiş ekle'));
  await tapAndSettle(tester, find.text('Galeri'));
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('taranan fiş düzeltilip kaydedilir', (tester) async {
    final repository = await startApp(tester, [
      'MİGROS',
      '01.12.2025',
      'TAM YGL SÜT 1L %1 *42,50',
      '*12,00',
      'TOPLAM *54,50',
    ]);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeShell)),
    );
    var saved = <Receipt>[];
    repository
        .watchReceipts(container.read(sessionProvider)!.homeId)
        .listen((receipts) => saved = receipts);

    await scan(tester);
    expect(find.text('Fiş onayı'), findsOneWidget);
    expect(find.byKey(const Key('totalWarning')), findsNothing);

    // Adsız satır varken kaydedilmez.
    await tapAndSettle(tester, find.text('Onayla'));
    expect(find.text('Ürün adını yaz.'), findsOneWidget);
    expect(saved, isEmpty);

    await tester.enterText(find.byKey(const Key('name1')), 'Ekmek');
    await tester.enterText(find.byKey(const Key('price1')), '10,00');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('totalWarning')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('price1')), '12,00');
    await tapAndSettle(tester, find.text('Onayla'));

    final receipt = saved.single;
    expect(receipt.market, 'Migros');
    expect(receipt.date, DateTime(2025, 12, 1));
    expect(receipt.totalKurus, 5450);
    expect(receipt.paidBy.name, 'Ayşe');
    expect(receipt.entries.map((entry) => entry.name), [
      'TAM YGL SÜT 1L',
      'Ekmek',
    ]);
    expect(receipt.entries.first.rawName, 'TAM YGL SÜT 1L');
  });

  testWidgets('ürün bir kez sorulur, listede işaret ve fiyat görünür', (
    tester,
  ) async {
    await startApp(tester, [
      'MİGROS',
      'TAM YGL SÜT 1L %1 *42,50',
      'TOPLAM *42,50',
    ]);
    await tester.enterText(find.byKey(const Key('itemName')), 'Süt');
    await tapAndSettle(tester, find.byTooltip('Ekle'));

    await scan(tester);
    await tapAndSettle(tester, find.text('Bu hangi ürün?'));
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Süt'));
    expect(find.text('Bu hangi ürün?'), findsNothing);
    await tapAndSettle(tester, find.text('Onayla'));

    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);
    expect(find.text('Bu ay 42,50 TL'), findsOneWidget);

    // Bildirim kapanmadan "Fiş ekle" düğmesini örter.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await scan(tester);
    expect(find.text('Bu hangi ürün?'), findsNothing);
    expect(find.text('Fişte: TAM YGL SÜT 1L'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));

    await tapAndSettle(tester, find.text('Fiyatlar').last);
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Süt'));
    expect(find.text('En ucuz: Migros'), findsOneWidget);
  });

  testWidgets('ay sonunda kimin kime vereceği görünür', (tester) async {
    // Özet uzun: paylaşım bölümü ancak yüksek ekranda kurulur.
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = await startApp(tester, const []);
    final session = ProviderScope.containerOf(
      tester.element(find.byType(HomeShell)),
    ).read(sessionProvider)!;
    final invite = await repository.createInvite(session.homeId);
    final mert = (await repository.joinHome('Mert', invite.code)).member;
    for (final (payer, kurus) in [(session.member, 520000), (mert, 320000)]) {
      await repository.saveReceipt(
        session.homeId,
        Receipt(
          market: 'Migros',
          date: DateTime.now(),
          paidBy: payer,
          totalKurus: kurus,
          entries: const [],
        ),
      );
    }
    await tester.pumpAndSettle();

    await tapAndSettle(tester, find.text('Özet').last);
    expect(find.text('Mert → Ayşe'), findsOneWidget);
    expect(find.text('1.000,00 TL'), findsOneWidget);
  });

  testWidgets('fişte seçilen reyon aynı üründe önerilir', (tester) async {
    await startApp(tester, const []);
    Future<void> openManual() async {
      await tapAndSettle(tester, find.text('Fiş ekle'));
      await tapAndSettle(tester, find.text('Elle gir'));
      await tester.enterText(find.byKey(const Key('name0')), 'Pril');
      await tester.pumpAndSettle();
    }

    await openManual();
    await tapAndSettle(tester, find.text('Reyon: Diğer'));
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Temizlik'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Market'), 'Bim');
    await tester.enterText(find.byKey(const Key('price0')), '80,00');
    await tapAndSettle(tester, find.text('Kaydet'));

    // Bildirim kapanmadan "Fiş ekle" düğmesini örter.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await openManual();
    expect(find.text('Reyon: Temizlik'), findsOneWidget);
  });

  testWidgets('elle girilen fiş Fişler sekmesinde görünür', (tester) async {
    await startApp(tester, const []);
    await tapAndSettle(tester, find.text('Fiş ekle'));
    await tapAndSettle(tester, find.text('Elle gir'));
    expect(find.byKey(const Key('totalWarning')), findsNothing);

    await tester.enterText(find.widgetWithText(TextFormField, 'Market'), 'Bim');
    await tester.enterText(find.byKey(const Key('name0')), 'Kaşar');
    await tester.enterText(find.byKey(const Key('price0')), '120,00');
    await tapAndSettle(tester, find.text('Kaydet'));

    await tapAndSettle(tester, find.text('Fişler').last);
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Bim'));
    expect(find.text('Kaşar'), findsOneWidget);
    expect(find.text('120,00 TL'), findsNWidgets(2));
  });
}
