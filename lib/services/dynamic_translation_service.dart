import 'package:get/get.dart';
import 'package:translator/translator.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DynamicTranslationService extends GetxService {
  final GoogleTranslator _translator = GoogleTranslator();
  SharedPreferences? _prefs;
  
  // In-memory cache: Map<targetLanguageCode, Map<originalText, translatedText>>
  final Map<String, Map<String, String>> _cache = {};

  @override
  void onInit() {
    super.onInit();
    _initPrefs();
  }

  Future<void> _initPrefs() async {
    _prefs = await SharedPreferences.getInstance();
  }

  Future<String> translate(String text, String targetLanguageStr) async {
    if (text.isEmpty) return text;
    
    // Parse language string (e.g., "hi_IN" -> "hi")
    final String langCode = targetLanguageStr.split('_')[0];
    
    // If target is english, usually the original is english, so return it
    if (langCode == 'en') return text;

    // Check memory cache
    if (_cache[langCode] != null && _cache[langCode]!.containsKey(text)) {
      return _cache[langCode]![text]!;
    }

    // Check persistent cache
    final cacheKey = 'trans_${langCode}_$text';
    if (_prefs != null) {
      final cachedText = _prefs!.getString(cacheKey);
      if (cachedText != null) {
        _cache.putIfAbsent(langCode, () => {})[text] = cachedText;
        return cachedText;
      }
    }

    // If offline or not cached, try to translate
    try {
      final translation = await _translator.translate(text, to: langCode);
      final translatedText = translation.text;

      // Save to memory cache
      _cache.putIfAbsent(langCode, () => {})[text] = translatedText;
      
      // Save to persistent cache
      if (_prefs != null) {
        await _prefs!.setString(cacheKey, translatedText);
      }
      
      return translatedText;
    } catch (e) {
      // If translation fails (e.g., offline), return original text gracefully
      print('Translation failed for $text: $e');
      return text;
    }
  }
}
