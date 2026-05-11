import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/language_controller.dart';
import '../../services/dynamic_translation_service.dart';

class DynamicTranslatableText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const DynamicTranslatableText(
    this.text, {
    Key? key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : super(key: key);

  @override
  State<DynamicTranslatableText> createState() => _DynamicTranslatableTextState();
}

class _DynamicTranslatableTextState extends State<DynamicTranslatableText> {
  final LanguageController _languageController = Get.find<LanguageController>();
  final DynamicTranslationService _translationService = Get.find<DynamicTranslationService>();

  String _displayText = '';
  bool _isTranslating = false;
  String _lastLanguageCode = '';

  @override
  void initState() {
    super.initState();
    _displayText = widget.text;
    _lastLanguageCode = _languageController.currentLanguage.value;
    
    if (_lastLanguageCode.split('_')[0] != 'en') {
      _translateText();
    }
  }

  @override
  void didUpdateWidget(DynamicTranslatableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _displayText = widget.text;
      if (_languageController.currentLanguage.value.split('_')[0] != 'en') {
        _translateText();
      }
    }
  }

  void _translateText() async {
    if (widget.text.isEmpty) return;

    final targetLang = _languageController.currentLanguage.value;
    
    setState(() {
      _isTranslating = true;
    });

    try {
      final translated = await _translationService.translate(widget.text, targetLang);
      if (mounted && _languageController.currentLanguage.value == targetLang) {
        setState(() {
          _displayText = translated;
          _isTranslating = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTranslating = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Listen for language changes dynamically
      final currentLang = _languageController.currentLanguage.value;
      if (currentLang != _lastLanguageCode) {
        _lastLanguageCode = currentLang;
        
        // Use Future.microtask to avoid setState during build
        Future.microtask(() {
          if (mounted) {
            _displayText = widget.text; // Reset to original instantly
            _translateText();
          }
        });
      }

      return AnimatedOpacity(
        opacity: _isTranslating ? 0.5 : 1.0,
        duration: const Duration(milliseconds: 300),
        child: Text(
          _displayText,
          style: widget.style,
          textAlign: widget.textAlign,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
        ),
      );
    });
  }
}
