import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'controllers/dashboard_controller.dart';
import 'controllers/auth_controller.dart';
import 'controllers/branding_controller.dart';
import 'controllers/language_controller.dart';
import 'services/dynamic_translation_service.dart';
import 'translations/app_translations.dart';
import 'ui/auth/login_page.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'services/offline_sync_service.dart';
import 'controllers/submission_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase initialization warning: $e');
  }
  
  await Get.putAsync(() => OfflineSyncService().init());
  Get.put(SubmissionController(), permanent: true);
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Services
    Get.put(OfflineSyncService());
    Get.put(DynamicTranslationService(), permanent: true);

    // Inject the root Controllers
    Get.put(AuthController(), permanent: true);
    Get.put(DashboardController(), permanent: true);
    Get.put(BrandingController(), permanent: true);
    Get.put(LanguageController(), permanent: true);

    final lightTheme = ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigo,
        brightness: Brightness.light,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: Colors.grey.shade50,
      useMaterial3: true,
      textTheme: GoogleFonts.outfitTextTheme(Theme.of(context).textTheme),
      cardTheme: CardTheme(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        color: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0,
        centerTitle: false,
      ),
    );

    final darkTheme = ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.indigoAccent,
        brightness: Brightness.dark,
        surface: const Color(0xFF1E293B), // Slate 800
      ),
      scaffoldBackgroundColor: const Color(0xFF0F172A), // Slate 900
      useMaterial3: true,
      textTheme: GoogleFonts.outfitTextTheme(Theme.of(context).textTheme.apply(
        bodyColor: Colors.grey.shade100,
        displayColor: Colors.white,
      )),
      cardTheme: CardTheme(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFF334155)), // Slate 700
        ),
        color: const Color(0xFF1E293B), // Slate 800
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0F172A), // Slate 900
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
    );

    return GetMaterialApp(
      title: 'Advanced Form Builder',
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: const Locale('en', 'US'), // Fallback until LanguageController loads
      fallbackLocale: const Locale('en', 'US'),
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system, // Dynamically tracks system preference initially
      home: const LoginPage(),
    );
  }
}
