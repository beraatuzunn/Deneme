import 'package:evsepeti/auth/auth_repository.dart';
import 'package:evsepeti/state/auth.dart';
import 'package:evsepeti/app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> createHome(WidgetTester tester, String name) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAccountProvider.overrideWithValue(
          const Account(name: 'Ayşe', email: 'ayse@ornek.com'),
        ),
      ],
      child: const EvSepetiApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('userName')), name);
  await tapAndSettle(tester, find.text('Ev oluştur'));
  await tapAndSettle(tester, find.text('Varsayılan liste'));
}

Future<void> addItem(WidgetTester tester, String name, String quantity) async {
  await tester.enterText(find.byKey(const Key('itemName')), name);
  await tester.enterText(find.byKey(const Key('itemQuantity')), quantity);
  await tapAndSettle(tester, find.byTooltip('Ekle'));
}

void main() {
  testWidgets('dört sekme arasında geçiş yapılır', (tester) async {
    await createHome(tester, 'Mert');
    expect(find.text('Liste boş'), findsOneWidget);

    await tapAndSettle(tester, find.text('Fişler').last);
    expect(find.text('Henüz fiş yok'), findsOneWidget);

    await tapAndSettle(tester, find.text('Fiyatlar').last);
    expect(find.text('Henüz fiyat yok'), findsOneWidget);

    await tapAndSettle(tester, find.text('Özet').last);
    expect(find.text('Özet hazır değil'), findsOneWidget);
  });

  testWidgets('ürün eklenir, işaretlenir, silinir', (tester) async {
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '2');
    expect(find.text('Süt'), findsOneWidget);
    expect(find.text('2 adet · ? ₺ · Mert ekledi'), findsOneWidget);

    await tapAndSettle(tester, find.byType(Checkbox));
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tapAndSettle(tester, find.byTooltip('Sil'));
    expect(find.text('Liste boş'), findsOneWidget);
  });

  testWidgets('alışveriş modunda satıra dokunmak işaretler', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '1');
    await addItem(tester, 'Ekmek', '1');
    await tapAndSettle(tester, find.text('Alışveriş modu'));
    expect(find.text('0/2 alındı'), findsOneWidget);

    await tapAndSettle(tester, find.text('Süt'));
    expect(find.text('1/2 alındı'), findsOneWidget);
    expect(find.byTooltip('Sil'), findsNothing);

    await tapAndSettle(tester, find.text('Alışveriş modu'));
    expect(find.text('1/2 alındı'), findsNothing);
    expect(find.byTooltip('Sil'), findsNWidgets(2));
  });

  testWidgets('ürünler reyona göre gruplanır, grup kapanır', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '1');
    await addItem(tester, 'Domates', '1');
    expect(find.text('Süt Ürünleri (1)'), findsOneWidget);

    await tapAndSettle(tester, find.text('Manav (1)'));
    expect(find.text('Domates'), findsNothing);
    expect(find.text('Süt'), findsOneWidget);

    await tapAndSettle(tester, find.text('Manav (1)'));
    expect(find.text('Domates'), findsOneWidget);
  });

  testWidgets('listedeki ürünün reyonu değiştirilir', (tester) async {
    await createHome(tester, 'Mert');
    await addItem(tester, 'Pril', '1');
    expect(find.text('Diğer (1)'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Düzenle'));
    await tapAndSettle(tester, find.text('Reyonu değiştir'));
    await tapAndSettle(tester, find.widgetWithText(ListTile, 'Temizlik'));

    expect(find.text('Temizlik (1)'), findsOneWidget);
    expect(find.text('Diğer (1)'), findsNothing);
  });

  testWidgets('miktar ve fiyat değişince toplam güncellenir', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '2');
    await addItem(tester, 'Ekmek', '1');
    expect(find.text('Tahmini Toplam: ?'), findsOneWidget);

    await tapAndSettle(tester, find.text('Süt'));
    await tester.enterText(find.byKey(const Key('editPrice')), '40');
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(find.text('Tahmini Toplam: 80,00 ₺ (+1 ürün ?)'), findsOneWidget);

    await tapAndSettle(tester, find.text('Süt'));
    await tapAndSettle(tester, find.byTooltip('Artır'));
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(find.text('Tahmini Toplam: 120,00 ₺ (+1 ürün ?)'), findsOneWidget);
    expect(find.text('3 adet · 120,00 ₺ · Mert ekledi'), findsOneWidget);
  });

  testWidgets('silinen ürün sık alınanlardan geri eklenir', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '2');
    await tapAndSettle(tester, find.byTooltip('Sil'));
    expect(find.text('Liste boş'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Sık alınanlar'));
    expect(find.text('1 kez eklendi'), findsOneWidget);
    await tapAndSettle(tester, find.text('Süt'));

    expect(find.text('Listede'), findsOneWidget);
    expect(find.text('2 adet · ? ₺ · Mert ekledi'), findsOneWidget);
  });

  testWidgets('şablon kaydedilir ve listeyle birleşir', (tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '2');
    await addItem(tester, 'Ekmek', '1');

    await tapAndSettle(tester, find.byTooltip('Şablonlar'));
    await tapAndSettle(tester, find.text('Bu listeyi şablon olarak kaydet'));
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(find.text('2 ürün'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    // İlk satır Süt: Süt Ürünleri grubu Diğer'den önce gelir.
    await tapAndSettle(tester, find.byTooltip('Sil').first);
    expect(find.text('Süt'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Şablonlar'));
    await tapAndSettle(tester, find.text('Haftalık liste'));

    expect(
      find.text('1 ürün eklendi, 1 tanesi zaten listedeydi.'),
      findsOneWidget,
    );
    expect(find.text('Süt'), findsOneWidget);
    expect(find.text('Ekmek'), findsOneWidget);
  });

  testWidgets('kodla katılan Ayşe, Mert\'in sütünü görür', (tester) async {
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '1');

    await tapAndSettle(tester, find.byType(BackButton));
    await tapAndSettle(tester, find.byTooltip('Davet kodu'));
    final code = tester
        .widget<SelectableText>(find.byKey(const Key('inviteCode')))
        .data!;
    await tapAndSettle(tester, find.text('Kapat'));
    await tapAndSettle(tester, find.byTooltip('Evden çık'));
    await tapAndSettle(tester, find.text('Çık'));

    await tester.enterText(find.byKey(const Key('userName')), 'Ayşe');
    await tester.enterText(find.byKey(const Key('joinCode')), code);
    await tapAndSettle(tester, find.text('Koda katıl'));
    await tapAndSettle(tester, find.text('Varsayılan liste'));

    expect(find.text('Süt'), findsOneWidget);
    expect(find.text('1 adet · ? ₺ · Mert ekledi'), findsOneWidget);
  });

  testWidgets('tanıtımdan kaydolunca ev kurma ekranı gelir', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: EvSepetiApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Atla'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('authName')), 'Ali');
    await tester.enterText(find.byKey(const Key('authEmail')), 'ali@ornek.com');
    await tester.enterText(find.byKey(const Key('authPassword')), '123456');
    await tester.ensureVisible(find.text('Kaydol'));
    await tester.tap(find.text('Kaydol'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('userName')), findsOneWidget);
    expect(find.text('Ali'), findsOneWidget);
  });
}
