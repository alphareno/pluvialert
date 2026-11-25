// lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/theme.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'config/dev_config.dart';
import 'services/cache_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF0D1F35),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  await dotenv.load(fileName: '.env');
  await Firebase.initializeApp();
  await Hive.initFlutter();
  await initializeDateFormatting('id_ID', null);
  DevConfig.printDevBanner();
  await NotificationService().initialize();
  await CacheService().clearExpiredCache();

  runApp(const ProviderScope(child: PluvialertApp()));
}

class PluvialertApp extends StatelessWidget {
  const PluvialertApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PLUVIALERT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
