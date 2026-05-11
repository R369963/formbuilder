import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/language_controller.dart';

class LanguageSelector extends StatelessWidget {
  final Color? iconColor;

  const LanguageSelector({Key? key, this.iconColor}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final LanguageController languageController = Get.find<LanguageController>();

    return PopupMenuButton<String>(
      icon: Icon(Icons.language, color: iconColor ?? Colors.grey.shade600),
      tooltip: 'language'.tr,
      onSelected: (String langCode) {
        languageController.changeLanguage(langCode);
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'en_US',
          child: Row(
            children: [
              Text('🇺🇸', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('English'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'en_US' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'es_ES',
          child: Row(
            children: [
              Text('🇪🇸', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('Español'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'es_ES' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'hi_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('हिंदी (Hindi)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'hi_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'bn_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('বাংলা (Bengali)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'bn_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'te_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('తెలుగు (Telugu)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'te_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'mr_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('मराठी (Marathi)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'mr_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ta_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('தமிழ் (Tamil)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'ta_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'gu_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('ગુજરાતી (Gujarati)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'gu_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'kn_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('ಕನ್ನಡ (Kannada)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'kn_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ml_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('മലയാളം (Malayalam)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'ml_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'pa_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('ਪੰਜਾਬੀ (Punjabi)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'pa_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'or_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('ଓଡ଼ିଆ (Odia)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'or_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ur_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('اردو (Urdu)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'ur_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'as_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('অসমীয়া (Assamese)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'as_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ne_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('नेपाली (Nepali)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'ne_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'sd_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('سنڌي (Sindhi)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'sd_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'kok_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('कोंकणी (Konkani)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'kok_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'ks_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('کٲشُر (Kashmiri)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'ks_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'mai_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('मैथिली (Maithili)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'mai_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'sat_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('ᱥᱟᱱᱛᱟᱲᱤ (Santali)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'sat_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
        PopupMenuItem<String>(
          value: 'mni_IN',
          child: Row(
            children: [
              Text('🇮🇳', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Text('মৈতৈলোন (Manipuri)'),
              const Spacer(),
              Obx(() => languageController.currentLanguage.value == 'mni_IN' 
                ? const Icon(Icons.check, color: Colors.green, size: 20) 
                : const SizedBox()),
            ],
          ),
        ),
      ],
    );
  }
}
