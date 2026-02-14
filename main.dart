import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'services.dart';

void main() async {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize SharedPreferences
  await SharedPrefsService.init();

  // Initialize Push Notifications
  try {
    await PushNotificationService.initialize();
  } catch (e) {
    debugPrint('Push notification init error: $e');
  }

  // Lock orientation to portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      // Status bar
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      // Navigation bar
      systemNavigationBarColor: Colors.white,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  // Global Flutter error handler
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    debugPrint('══════════════════════════════════════');
    debugPrint('FlutterError Caught:');
    debugPrint('Exception: ${details.exceptionAsString()}');
    debugPrint('Library: ${details.library}');
    debugPrint('Context: ${details.context?.toString()}');
    debugPrint('══════════════════════════════════════');
  };

  // Catch async errors
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('══════════════════════════════════════');
    debugPrint('PlatformDispatcher Error:');
    debugPrint('Error: $error');
    debugPrint('Stack: $stack');
    debugPrint('══════════════════════════════════════');
    return true;
  };

  // Run app with Riverpod
  runApp(
    const ProviderScope(
      child: EarningApp(),
    ),
  );
}