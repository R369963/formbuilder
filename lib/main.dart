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
import 'ui/dashboard/dashboard_page.dart';
import 'ui/super_admin/super_admin_dashboard.dart';
import 'ui/mobile/mobile_dashboard.dart';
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
  final authController = await Get.putAsync(() => AuthController().init(), permanent: true);
  Get.put(SubmissionController(), permanent: true);
  
  Widget initialHome = const LoginPage();
  if (authController.isLoggedIn()) {
     final user = authController.currentUser.value;
     if (user != null) {
       if (user.isSuperAdmin) {
         initialHome = const SuperAdminDashboard();
       } else if (user.isAdmin) {
         initialHome = const DashboardPage();
       } else {
         initialHome = const MobileDashboardPage();
       }
     }
  }
  
  runApp(MyApp(initialHome: initialHome));
}

class MyApp extends StatelessWidget {
  final Widget initialHome;
  
  const MyApp({super.key, required this.initialHome});

  @override
  Widget build(BuildContext context) {
    // Services
    Get.put(OfflineSyncService());
    Get.put(DynamicTranslationService(), permanent: true);

    // Inject the root Controllers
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
      home: initialHome,
    );
  }
}
