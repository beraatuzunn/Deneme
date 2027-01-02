import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'auth/auth_repository.dart';
import 'auth/firebase_auth_repository.dart';
import 'data/firestore_home_repository.dart';
import 'firebase_options.dart';
import 'reminders/local_reminder_scheduler.dart';
import 'state/auth.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final auth = FirebaseAuthRepository();
  Account? account;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    account = await auth.currentAccount();
  } catch (error) {
    // Telefonda okunabilsin diye hata ekrana yazılır.
    runApp(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: SelectableText('Firebase başlatılamadı:\n\n$error'),
            ),
          ),
        ),
      ),
    );
    return;
  }
  runApp(
    ProviderScope(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        initialAccountProvider.overrideWithValue(account),
        homeRepositoryProvider.overrideWithValue(FirestoreHomeRepository()),
        reminderSchedulerProvider.overrideWithValue(LocalReminderScheduler()),
      ],
      child: const EvSepetiApp(),
    ),
  );
}
