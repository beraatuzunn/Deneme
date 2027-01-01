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
    expect(find.text('2 · Mert ekledi'), findsOneWidget);

    await tapAndSettle(tester, find.byType(Checkbox));
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isTrue);

    await tapAndSettle(tester, find.byTooltip('Sil'));
    expect(find.text('Liste boş'), findsOneWidget);
  });

  testWidgets('kodla katılan Ayşe, Mert\'in sütünü görür', (tester) async {
    await createHome(tester, 'Mert');
    await addItem(tester, 'Süt', '1');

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

    expect(find.text('Süt'), findsOneWidget);
    expect(find.text('1 · Mert ekledi'), findsOneWidget);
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
