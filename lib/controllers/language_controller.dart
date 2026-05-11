import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageController extends GetxController {
  final RxString currentLanguage = 'en_US'.obs;
  SharedPreferences? _prefs;

  @override
  void onInit() {
    super.onInit();
    _loadSavedLanguage();
  }

  Future<void> _loadSavedLanguage() async {
    _prefs = await SharedPreferences.getInstance();
    final String? savedLang = _prefs?.getString('app_language');
    if (savedLang != null) {
      currentLanguage.value = savedLang;
      _updateLocale(savedLang);
    } else {
      // Fallback to device locale if none saved
      final deviceLocale = Get.deviceLocale;
      if (deviceLocale != null) {
        final langCode = '${deviceLocale.languageCode}_${deviceLocale.countryCode ?? 'US'}';
        currentLanguage.value = langCode;
      }
    }
  }

  void _updateLocale(String langCode) {
    final parts = langCode.split('_');
    if (parts.length == 2) {
      Get.updateLocale(Locale(parts[0], parts[1]));
    } else {
      Get.updateLocale(Locale(langCode));
    }
  }

  Future<void> changeLanguage(String langCode) async {
    currentLanguage.value = langCode;
    _updateLocale(langCode);
    if (_prefs == null) {
      _prefs = await SharedPreferences.getInstance();
    }
    await _prefs?.setString('app_language', langCode);
  }
}
