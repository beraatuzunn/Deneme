import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/home_repository.dart';
import 'screens/home_shell.dart';
import 'screens/intro_screen.dart';
import 'screens/onboarding_screen.dart';
import 'state/auth.dart';
import 'state/providers.dart';
import 'theme/app_theme.dart';
import 'widgets/reminder_keeper.dart';

class EvSepetiApp extends StatelessWidget {
  const EvSepetiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'EvSepeti',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => ReminderKeeper(child: child!),
      home: const _Root(),
    );
  }
}

class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(accountProvider) == null) return const IntroScreen();
    if (ref.watch(sessionProvider) != null) return const HomeShell();
    final restore = ref.watch(restoreSessionProvider);
    if (restore.hasError) {
      final error = restore.error;
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(error is InviteException ? error.message : '$error'),
              FilledButton(
                onPressed: () => ref.invalidate(restoreSessionProvider),
                child: const Text('Tekrar dene'),
              ),
              TextButton(
                onPressed: ref.read(accountProvider.notifier).signOut,
                child: const Text('Hesaptan çık'),
              ),
            ],
          ),
        ),
      );
    }
    if (restore.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const OnboardingScreen();
  }
}
