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

    return GetMaterialApp(
      title: 'Advanced Form Builder',
      debugShowCheckedModeBanner: false,
      translations: AppTranslations(),
      locale: const Locale('en', 'US'), // Fallback until LanguageController loads
      fallbackLocale: const Locale('en', 'US'),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
        textTheme: GoogleFonts.interTextTheme(
          Theme.of(context).textTheme,
        ),
      ),
      home: const LoginPage(),
    );
  }
}
