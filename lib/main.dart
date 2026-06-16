import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'themes/app_theme.dart';
import 'routes/app_router.dart';
import 'services/notification_service.dart';
import 'providers/service_provider.dart';
import 'services/audio_recorder_service.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();
  await configureAudioSession();

  // Try to initialize Firebase, but don't block the app if it fails
  bool firebaseReady = false;
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    firebaseReady = true;
    debugPrint('✅ Firebase initialized successfully');
  } catch (e) {
    debugPrint('⚠️ Firebase initialization failed: $e');
    debugPrint('   The app will run without push notifications.');
  }

  final container = ProviderContainer();

  // Only initialize notifications if Firebase is ready
  if (firebaseReady) {
    unawaited(container.read(notificationServiceProvider).initialize().catchError((e) {
      debugPrint('⚠️ Notification service failed: $e');
    }));
  }

  // Always run the app, regardless of Firebase/notification status
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'Chat CRM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
