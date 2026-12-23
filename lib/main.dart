import 'dart:ui' show PlatformDispatcher;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'app/home_shell.dart';
import 'app/providers.dart';
import 'app/theme.dart';
import 'core/services/push_notification_service.dart';
import 'core/utils/zurich_time.dart';
import 'features/auth/login_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ensureZurichTimezoneInitialized();
  await Future.wait([
    initializeDateFormatting('de_CH'),
    initializeDateFormatting('en_GB'),
  ]);

  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  // Production-ready global error handlers (ready to forward to Crashlytics)
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[UncaughtError] $error\n$stack');
    return true;
  };

  runApp(const ProviderScope(child: Coiffeur4YouOwnerApp()));
}

class Coiffeur4YouOwnerApp extends ConsumerWidget {
  const Coiffeur4YouOwnerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localeCode = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);

    return MaterialApp(
      title: t.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildSalonTheme(),
      locale: Locale(localeCode),
      supportedLocales: const [Locale('de'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends ConsumerWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(demoModeProvider)) {
      return const HomeShell(user: null, isDemo: true);
    }

    final firebaseConfigured = ref.watch(firebaseConfiguredProvider);
    if (!firebaseConfigured) {
      return const LoginScreen();
    }

    final authAsync = ref.watch(authUserProvider);
    return authAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (_, _) => const LoginScreen(),
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }
        final claimAsync = ref.watch(isOwnerClaimProvider);
        return claimAsync.when(
          loading: () => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          error: (_, _) => const LoginScreen(),
          data: (isOwner) {
            if (!isOwner) return const LoginScreen();
            return HomeShell(user: user);
          },
        );
      },
    );
  }
}
