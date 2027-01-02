import 'package:evsepeti/app.dart';
import 'package:evsepeti/auth/auth_repository.dart';
import 'package:evsepeti/reminders/reminder.dart';
import 'package:evsepeti/reminders/reminder_scheduler.dart';
import 'package:evsepeti/state/auth.dart';
import 'package:evsepeti/state/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'widget_test.dart' show tapAndSettle;

class RecordingScheduler extends NoopReminderScheduler {
  List<Reminder> synced = const [];

  @override
  Future<void> sync(List<Reminder> reminders) async {
    synced = reminders;
  }
}

Future<RecordingScheduler> openReminders(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final scheduler = RecordingScheduler();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        initialAccountProvider.overrideWithValue(
          const Account(name: 'Ayşe', email: 'ayse@ornek.com'),
        ),
        reminderSchedulerProvider.overrideWithValue(scheduler),
      ],
      child: const EvSepetiApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('userName')), 'Ayşe');
  await tapAndSettle(tester, find.text('Ev oluştur'));
  await tapAndSettle(tester, find.byTooltip('Bildirimlerim'));
  return scheduler;
}

void main() {
  testWidgets('sabit hatırlatıcı eklenir, kapatılır, silinir', (tester) async {
    final scheduler = await openReminders(tester);
    expect(find.text('Henüz hatırlatıcı yok'), findsOneWidget);

    await tapAndSettle(tester, find.text('Yeni hatırlatıcı'));
    await tester.enterText(find.byKey(const Key('reminderTitle')), 'Süt al');
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(find.text('Süt al'), findsOneWidget);
    // Form ve liste açıkken de cihazla eşitlenir.
    expect(scheduler.synced.single.title, 'Süt al');

    await tapAndSettle(tester, find.byType(Switch));
    expect(scheduler.synced.single.isOn, isFalse);

    await tapAndSettle(tester, find.byTooltip('Hatırlatıcıyı sil'));
    await tapAndSettle(tester, find.text('Sil'));
    expect(find.text('Henüz hatırlatıcı yok'), findsOneWidget);
    expect(scheduler.synced, isEmpty);
  });

  testWidgets('değişken hatırlatıcı zaman ya da tekrar ister', (tester) async {
    await openReminders(tester);
    await tapAndSettle(tester, find.text('Yeni hatırlatıcı'));
    await tapAndSettle(tester, find.text('Değişken'));
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(
      find.text('İleri bir zaman ekle ya da tekrar seç.'),
      findsOneWidget,
    );

    await tapAndSettle(tester, find.text('Her gün'));
    await tapAndSettle(tester, find.text('Kaydet'));
    expect(find.text('Her gün 18:00'), findsOneWidget);
  });
}
