import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:camera/camera.dart';
import 'package:record/record.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:video_player/video_player.dart';
import 'dart:async';
import '../../models/form_models.dart';
import '../../models/submission_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/submission_controller.dart';
import '../../controllers/branding_controller.dart';
import '../widgets/dynamic_translatable_text.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class MobileFormFiller extends StatefulWidget {
  final FormModel form;
  final FormSubmission? submissionToEdit;
  const MobileFormFiller({Key? key, required this.form, this.submissionToEdit}) : super(key: key);

  @override
  State<MobileFormFiller> createState() => _MobileFormFillerState();
}

class _MobileFormFillerState extends State<MobileFormFiller> {
  final Map<String, dynamic> _answers = {};
  final Map<String, TextEditingController> _controllers = {};
  final AuthController _auth = Get.find<AuthController>();
  final SubmissionController _subController = Get.find<SubmissionController>();
  final BrandingController _brandingController = Get.find<BrandingController>();

  @override
  void initState() {
    super.initState();
    if (widget.submissionToEdit != null) {
      _answers.addAll(widget.submissionToEdit!.answers);
    }
  }

  @override
  void dispose() {
    for (var controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _getController(String questionId) {
    if (!_controllers.containsKey(questionId)) {
      final initialVal = _answers[questionId]?.toString() ?? '';
      _controllers[questionId] = TextEditingController(text: initialVal);
    }
    return _controllers[questionId]!;
  }

  /// Converts every answer value to a plain String so Google Sheets
  /// never receives raw int / bool / DateTime / List objects.
  Map<String, String> _sanitizeAnswers() {
    final Map<String, String> clean = {};
    for (final entry in _answers.entries) {
      final v = entry.value;
      if (v == null) {
        clean[entry.key] = '';
      } else if (v is DateTime) {
        clean[entry.key] = v.toIso8601String();
      } else if (v is List) {
        clean[entry.key] = v.map((e) => e?.toString() ?? '').join(', ');
      } else if (v is Map) {
        clean[entry.key] = v.entries
            .map((e) => '${e.key}: ${e.value}')
            .join(', ');
      } else {
        // int, double, bool, String — all become String
        clean[entry.key] = v.toString();
      }
    }
    return clean;
  }

  Future<void> _submit() async {
    final user = _auth.currentUser.value;
    if (user == null) {
      AppSnackbar.show('Error', 'Not logged in');
      return;
    }

    final submission = FormSubmission(
      id: widget.submissionToEdit?.id ?? const Uuid().v4(),
      formId: widget.form.id!,
      formName: widget.form.title,
      userId: user.uid,
      companyId: user.companyId ?? 'unknown',
      answers: _sanitizeAnswers(), // ← all values guaranteed to be String
      createdAt: widget.submissionToEdit?.createdAt ?? DateTime.now(),
    );

    Get.dialog(
      Center(
        child: Material(
          color: Colors.transparent,
          child: Builder(
            builder: (ctx) {
              final isDark2 = Theme.of(ctx).brightness == Brightness.dark;
              return Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark2 ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: const BorderRadius.all(Radius.circular(16)),
                  border: isDark2 ? Border.all(color: const Color(0xFF334155)) : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    const SizedBox(width: 16),
                    Text('Saving...', style: TextStyle(fontSize: 16, color: isDark2 ? Colors.white : Colors.black87)),
                  ],
                ),
              );
            },
          ),
        ),
      ),
      barrierDismissible: false,
    );

    await _subController.submitForm(submission, manualFormModel: widget.form);
    
    Get.back(); // close dialog
    Get.back(); // close form filler
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Obx(() {
      final themeColor = _brandingController.themeColor;
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
        appBar: AppBar(
          title: DynamicTranslatableText(
            widget.form.title,
            style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : themeColor),
          ),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          foregroundColor: isDark ? Colors.white : themeColor,
          elevation: isDark ? 0 : 1,
          surfaceTintColor: Colors.transparent,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DynamicTranslatableText(
                widget.form.description,
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 32),
              ..._buildQuestions(isDark),
              const SizedBox(height: 32),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: themeColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text('submit_form'.tr, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      );
    });
  }

  List<Widget> _buildQuestions(bool isDark) {
    List<Widget> children = [];
    for (var section in widget.form.sections) {
      for (var question in section.questions) {
        children.add(_buildQuestionWidget(question, isDark));
        children.add(const SizedBox(height: 24));
      }
    }
    return children;
  }

  Widget _buildQuestionWidget(QuestionModel question, bool isDark) {
    if (question.type == QuestionType.show) {
      return Container(
        decoration: BoxDecoration(
          color: isDark
              ? _brandingController.themeColor.withOpacity(0.12)
              : _brandingController.themeColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _brandingController.themeColor.withOpacity(0.25)),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DynamicTranslatableText(
              question.title.isEmpty ? 'Section Header' : question.title,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _brandingController.themeColor),
            ),
            if (question.description.isNotEmpty) ...[
              const SizedBox(height: 6),
              DynamicTranslatableText(
                question.description,
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade700,
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: const Color(0xFF334155)) : null,
        boxShadow: isDark
            ? null
            : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: DynamicTranslatableText(
                    question.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                if (question.isRequired)
                  Text(' *', style: TextStyle(color: Colors.red.shade400, fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            if (question.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              DynamicTranslatableText(question.description, style: TextStyle(color: Colors.grey.shade500, fontSize: 13, height: 1.4)),
            ],
            const SizedBox(height: 20),
            _buildInputForType(question, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildInputForType(QuestionModel question, bool isDark) {
    switch (question.type) {
      case QuestionType.show:
        return const SizedBox.shrink();

      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
      case QuestionType.phone:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          keyboardType: question.type == QuestionType.number ? TextInputType.number : (question.type == QuestionType.phone ? TextInputType.phone : TextInputType.text),
          onChanged: (val) => _answers[question.id] = val,
        );
        
      case QuestionType.address:
      case QuestionType.longText:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          maxLines: 4,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.url:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            prefixIcon: const Icon(Icons.link),
            hintText: 'https://',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.decimal:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            prefixIcon: const Icon(Icons.money),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.price:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            prefixText: '\$ ',
            prefixStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.percent:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            suffixText: '%',
            suffixStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.yesNo:
        final rawVal = _answers[question.id];
        bool? initialBool;
        if (rawVal != null) {
          initialBool = rawVal == true || rawVal.toString() == 'true';
        }
        return _MobileInteractiveYesNo(
          themeColor: _brandingController.themeColor,
          initialValue: initialBool,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.color:
        return _MobileInteractiveColorPicker(
          themeColor: _brandingController.themeColor,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.date:
        return _MobileInteractiveDateOnly(
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.time:
        return _MobileInteractiveTimeOnly(
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.multipleChoice:
        return Column(
          children: question.options.map((opt) => RadioListTile(
            value: opt.value,
            groupValue: _answers[question.id],
            title: DynamicTranslatableText(opt.label),
            onChanged: (val) {
              setState(() => _answers[question.id] = val);
            },
            contentPadding: EdgeInsets.zero,
          )).toList(),
        );

      case QuestionType.dropdown:
        return DropdownButtonFormField<String>(
          value: _answers[question.id]?.toString(),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 16),
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _brandingController.themeColor, width: 2)),
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
          dropdownColor: isDark ? const Color(0xFF334155) : Colors.white,
          items: question.options.map((opt) => DropdownMenuItem(value: opt.value, child: DynamicTranslatableText(opt.label))).toList(),
          onChanged: (val) {
             if (val != null) setState(() => _answers[question.id] = val);
          },
        );

      case QuestionType.rating:
        final rawVal = _answers[question.id];
        int? initialRating;
        if (rawVal != null) {
          initialRating = int.tryParse(rawVal.toString()) ?? (rawVal is int ? rawVal : null);
        }
        return _MobileInteractiveRating(
          maxRating: question.ratingScale ?? 5,
          initialValue: initialRating,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.opinionScale:
        final rawVal = _answers[question.id];
        int? initialScale;
        if (rawVal != null) {
          initialScale = int.tryParse(rawVal.toString()) ?? (rawVal is int ? rawVal : null);
        }
        return _MobileInteractiveOpinionScale(
          maxScale: question.ratingScale ?? 10,
          themeColor: _brandingController.themeColor,
          initialValue: initialScale,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.fileUpload:
        return _MobileInteractiveMediaButton(
          icon: Icons.upload_file, 
          initialLabel: 'Choose File', 
          type: question.type,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.location:
        return _MobileInteractiveMediaButton(
          icon: Icons.location_on, 
          initialLabel: 'Get Location', 
          type: question.type,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.photo:
      case QuestionType.video:
        return _MobileLiveCameraCapture(
          type: question.type,
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.audio:
        return _MobileLiveAudioCapture(
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      case QuestionType.dateTime:
        return _MobileInteractiveDateTime(
          onChanged: (val) => setState(() => _answers[question.id] = val),
        );

      default:
        return TextField(
          controller: _getController(question.id),
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            hintText: 'Input for ${question.type.name}',
            isDense: true,
            filled: true,
            fillColor: isDark ? const Color(0xFF334155) : Colors.grey.shade50,
          ),
          onChanged: (val) => _answers[question.id] = val,
        );
    }
  }
}

class _MobileInteractiveMediaButton extends StatefulWidget {
  final IconData icon;
  final String initialLabel;
  final QuestionType type;
  final Function(String) onChanged;
  const _MobileInteractiveMediaButton({Key? key, required this.icon, required this.initialLabel, required this.type, required this.onChanged}) : super(key: key);
  @override
  __MobileInteractiveMediaButtonState createState() => __MobileInteractiveMediaButtonState();
}
class __MobileInteractiveMediaButtonState extends State<_MobileInteractiveMediaButton> {
  bool _completed = false;
  String? _label;

  @override
  void initState() {
    super.initState();
    _label = widget.initialLabel;
  }

  Future<void> _handleTap() async {
    try {
      if (widget.type == QuestionType.photo || widget.type == QuestionType.video) {
        final ImagePicker picker = ImagePicker();
        XFile? file = widget.type == QuestionType.photo
            ? await picker.pickImage(source: ImageSource.camera)
            : await picker.pickVideo(source: ImageSource.camera);
        if (file != null) {
          setState(() {
            _completed = true;
            _label = file.name;
          });
          widget.onChanged(file.path);
        }
      } else if (widget.type == QuestionType.fileUpload || widget.type == QuestionType.audio) {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: widget.type == QuestionType.audio ? FileType.audio : FileType.any,
        );
        if (result != null) {
          setState(() {
            _completed = true;
            _label = result.files.single.name;
          });
          if (result.files.single.path != null) {
            widget.onChanged(result.files.single.path!);
          } else {
            widget.onChanged(result.files.single.name);
          }
        }
      } else if (widget.type == QuestionType.location) {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          AppSnackbar.show('Error', 'Location services are disabled.');
          return;
        }
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            AppSnackbar.show('Error', 'Location permissions are denied');
            return;
          }
        }
        if (permission == LocationPermission.deniedForever) {
          AppSnackbar.show('Error', 'Location permissions are permanently denied.');
          return;
        }
        Position position = await Geolocator.getCurrentPosition();
        String locStr = '${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        setState(() {
          _completed = true;
          _label = locStr;
        });
        widget.onChanged(locStr);
      }
    } catch (e) {
      AppSnackbar.show('Error', 'Action failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: _handleTap,
        icon: Icon(_completed ? Icons.check_circle : widget.icon, color: _completed ? Colors.green : null),
        label: Text(_label ?? '', style: TextStyle(color: _completed ? Colors.green : null)),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          side: _completed ? const BorderSide(color: Colors.green) : null,
        ),
      )
    );
  }
}

class _MobileInteractiveRating extends StatefulWidget {
  final int maxRating;
  final Function(int) onChanged;
  final int? initialValue;
  const _MobileInteractiveRating({Key? key, required this.maxRating, required this.onChanged, this.initialValue}) : super(key: key);
  @override
  __MobileInteractiveRatingState createState() => __MobileInteractiveRatingState();
}
class __MobileInteractiveRatingState extends State<_MobileInteractiveRating> {
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialValue ?? 0;
  }
  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(widget.maxRating, (index) => GestureDetector(
        onTap: () {
          setState(() => _rating = index + 1);
          widget.onChanged(_rating);
        },
        child: Padding(
          padding: const EdgeInsets.all(4.0),
          child: Icon(
            index < _rating ? Icons.star : Icons.star_border, 
            color: Colors.amber, 
            size: 40
          ),
        ),
      )),
    );
  }
}

class _MobileInteractiveOpinionScale extends StatefulWidget {
  final int maxScale;
  final Function(int) onChanged;
  final Color themeColor;
  final int? initialValue;
  const _MobileInteractiveOpinionScale({Key? key, required this.maxScale, required this.onChanged, required this.themeColor, this.initialValue}) : super(key: key);
  @override
  __MobileInteractiveOpinionScaleState createState() => __MobileInteractiveOpinionScaleState();
}
class __MobileInteractiveOpinionScaleState extends State<_MobileInteractiveOpinionScale> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null) {
      _selected = widget.initialValue! - 1;
    }
  }
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(widget.maxScale, (index) => GestureDetector(
        onTap: () {
          setState(() => _selected = index);
          widget.onChanged(index + 1);
        },
        child: Container(
          width: 44, height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _selected == index ? widget.themeColor : Colors.transparent,
            border: Border.all(color: widget.themeColor), 
            borderRadius: BorderRadius.circular(4)
          ),
          child: Text('${index + 1}', style: TextStyle(color: _selected == index ? Colors.white : widget.themeColor, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
      )),
    );
  }
}

class _MobileInteractiveDateTime extends StatefulWidget {
  final Function(DateTime) onChanged;
  const _MobileInteractiveDateTime({Key? key, required this.onChanged}) : super(key: key);
  @override
  __MobileInteractiveDateTimeState createState() => __MobileInteractiveDateTimeState();
}
class __MobileInteractiveDateTimeState extends State<_MobileInteractiveDateTime> {
  DateTime? _selectedDate;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final date = await showDatePicker(
          context: context, 
          initialDate: DateTime.now(), 
          firstDate: DateTime(2000), 
          lastDate: DateTime(2100)
        );
        if (date != null) {
          setState(() => _selectedDate = date);
          widget.onChanged(date);
        }
      },
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: _selectedDate == null ? 'Select Date' : '${_selectedDate!.toLocal()}'.split(' ')[0],
        suffixIcon: const Icon(Icons.calendar_today)
      )
    );
  }
}

class _MobileLiveCameraCapture extends StatefulWidget {
  final QuestionType type;
  final Function(String) onChanged;
  
  const _MobileLiveCameraCapture({Key? key, required this.type, required this.onChanged}) : super(key: key);
  @override
  __MobileLiveCameraCaptureState createState() => __MobileLiveCameraCaptureState();
}

class __MobileLiveCameraCaptureState extends State<_MobileLiveCameraCapture> {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isRecording = false;
  XFile? _capturedFile;
  VideoPlayerController? _videoController;
  bool _isCameraActive = false;

  @override
  void initState() {
    super.initState();
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _controller = CameraController(_cameras![0], ResolutionPreset.medium);
        await _controller!.initialize();
        if (mounted) setState(() {});
      }
    } catch (e) {
      AppSnackbar.show('Camera Error', e.toString());
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _takePhoto() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      final file = await _controller!.takePicture();
      setState(() => _capturedFile = file);
      widget.onChanged(file.path);
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to take photo: $e');
    }
  }

  Future<void> _startRecording() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    try {
      await _controller!.startVideoRecording();
      setState(() => _isRecording = true);
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    if (_controller == null || !_controller!.value.isRecordingVideo) return;
    try {
      final file = await _controller!.stopVideoRecording();
      setState(() {
        _isRecording = false;
        _capturedFile = file;
      });
      widget.onChanged(file.path);
      _videoController = VideoPlayerController.networkUrl(Uri.parse(file.path));
      await _videoController!.initialize();
      setState((){});
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to stop recording: $e');
    }
  }

  void _retake() {
    setState(() {
      _capturedFile = null;
      _videoController?.dispose();
      _videoController = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_capturedFile != null) {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (widget.type == QuestionType.photo)
              Image.network(_capturedFile!.path, height: 200, fit: BoxFit.contain)
            else if (widget.type == QuestionType.video && _videoController != null && _videoController!.value.isInitialized)
              SizedBox(
                height: 200, 
                child: AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      VideoPlayer(_videoController!),
                      IconButton(
                        icon: Icon(_videoController!.value.isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white, size: 40),
                        onPressed: () {
                          setState(() {
                            _videoController!.value.isPlaying ? _videoController!.pause() : _videoController!.play();
                          });
                        },
                      )
                    ]
                  )
                )
              ),
            const SizedBox(height: 16),
            Text('Captured: ${_capturedFile!.name}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 8),
            OutlinedButton.icon(onPressed: _retake, icon: const Icon(Icons.refresh), label: const Text('Retake'))
          ],
        ),
      );
    }

    if (!_isCameraActive) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        child: ElevatedButton.icon(
          onPressed: () {
            setState(() => _isCameraActive = true);
            _initCamera();
          },
          icon: Icon(widget.type == QuestionType.photo ? Icons.camera_alt : Icons.videocam),
          label: Text(widget.type == QuestionType.photo ? 'Open Camera' : 'Start Video Record'),
        ),
      );
    }

    if (_controller == null || !_controller!.value.isInitialized) {
      return Container(height: 200, alignment: Alignment.center, color: Colors.grey.shade200, child: const CircularProgressIndicator());
    }

    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
      child: Column(
        children: [
          SizedBox(
            height: 300,
            width: double.infinity,
            child: Container(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: _controller!.value.aspectRatio,
                  child: CameraPreview(_controller!),
                )
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            child: widget.type == QuestionType.photo
              ? ElevatedButton.icon(onPressed: _takePhoto, icon: const Icon(Icons.camera_alt), label: const Text('Take Photo'))
              : ElevatedButton.icon(
                  onPressed: _isRecording ? _stopRecording : _startRecording, 
                  icon: Icon(_isRecording ? Icons.stop : Icons.videocam), 
                  label: Text(_isRecording ? 'Stop Recording' : 'Start Recording'),
                  style: ElevatedButton.styleFrom(backgroundColor: _isRecording ? Colors.red : Colors.blue, foregroundColor: Colors.white),
                ),
          )
        ],
      ),
    );
  }
}

class _MobileLiveAudioCapture extends StatefulWidget {
  final Function(String) onChanged;
  
  const _MobileLiveAudioCapture({Key? key, required this.onChanged}) : super(key: key);
  @override
  __MobileLiveAudioCaptureState createState() => __MobileLiveAudioCaptureState();
}

class __MobileLiveAudioCaptureState extends State<_MobileLiveAudioCapture> {
  late final AudioRecorder _audioRecorder;
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isRecording = false;
  String? _audioPath;
  String? _fileName;
  bool _isPlaying = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        await _audioRecorder.start(const RecordConfig(), path: ''); 
        setState(() => _isRecording = true);
      } else {
        AppSnackbar.show('Error', 'Microphone permission denied');
      }
    } catch (e) {
      AppSnackbar.show('Error', 'Failed to start recording: $e');
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      if (path != null) {
        setState(() {
          _isRecording = false;
          _audioPath = path;
          _fileName = 'audio_capture_${DateTime.now().millisecondsSinceEpoch}.m4a';
        });
        widget.onChanged(path);
      }
    } catch (e) {
      setState(() => _isRecording = false);
      AppSnackbar.show('Error', 'Failed to stop recording: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_audioPath != null) {
      return Container(
        decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: Icon(_isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 48, color: Colors.blue),
                  onPressed: () {
                    if (_isPlaying) {
                      _audioPlayer.pause();
                    } else {
                      _audioPlayer.play(DeviceFileSource(_audioPath!));
                    }
                  },
                ),
                const SizedBox(width: 16),
                Expanded(child: Text(_fileName!, overflow: TextOverflow.ellipsis)),
              ],
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _audioPath = null;
                  _audioPlayer.stop();
                });
              }, 
              icon: const Icon(Icons.refresh), 
              label: const Text('Retake')
            )
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.all(24),
      alignment: Alignment.center,
      child: Column(
        children: [
          if (_isRecording) const Icon(Icons.mic, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _isRecording ? _stopRecording : _startRecording,
            icon: Icon(_isRecording ? Icons.stop : Icons.mic),
            label: Text(_isRecording ? 'Stop Recording' : 'Start Recording'),
            style: ElevatedButton.styleFrom(
              backgroundColor: _isRecording ? Colors.red : Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12)
            ),
          )
        ],
      ),
    );
  }
}

class _MobileInteractiveYesNo extends StatefulWidget {
  final Color themeColor;
  final Function(bool) onChanged;
  final bool? initialValue;
  const _MobileInteractiveYesNo({Key? key, required this.themeColor, required this.onChanged, this.initialValue}) : super(key: key);
  @override
  __MobileInteractiveYesNoState createState() => __MobileInteractiveYesNoState();
}

class __MobileInteractiveYesNoState extends State<_MobileInteractiveYesNo> {
  bool? _val;

  @override
  void initState() {
    super.initState();
    _val = widget.initialValue;
  }
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () {
              setState(() => _val = true);
              widget.onChanged(true);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _val == true ? widget.themeColor : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _val == true ? widget.themeColor : Colors.grey.shade300)
              ),
              alignment: Alignment.center,
              child: Text('Yes', style: TextStyle(fontWeight: FontWeight.bold, color: _val == true ? Colors.white : Colors.black87)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: InkWell(
            onTap: () {
              setState(() => _val = false);
              widget.onChanged(false);
            },
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: _val == false ? Colors.red.shade400 : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _val == false ? Colors.red.shade400 : Colors.grey.shade300)
              ),
              alignment: Alignment.center,
              child: Text('No', style: TextStyle(fontWeight: FontWeight.bold, color: _val == false ? Colors.white : Colors.black87)),
            ),
          ),
        ),
      ],
    );
  }
}

class _MobileInteractiveColorPicker extends StatefulWidget {
  final Color themeColor;
  final Function(String) onChanged;
  const _MobileInteractiveColorPicker({Key? key, required this.themeColor, required this.onChanged}) : super(key: key);
  @override
  __MobileInteractiveColorPickerState createState() => __MobileInteractiveColorPickerState();
}

class __MobileInteractiveColorPickerState extends State<_MobileInteractiveColorPicker> {
  final List<Color> colors = [
    Colors.red, Colors.pink, Colors.purple, Colors.deepPurple,
    Colors.indigo, Colors.blue, Colors.lightBlue, Colors.cyan,
    Colors.teal, Colors.green, Colors.lightGreen, Colors.lime,
    Colors.yellow, Colors.amber, Colors.orange, Colors.deepOrange,
    Colors.brown, Colors.grey, Colors.blueGrey, Colors.black,
  ];
  Color? _selectedColor;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10, runSpacing: 10,
      children: colors.map((c) => GestureDetector(
        onTap: () {
          setState(() => _selectedColor = c);
          widget.onChanged('#${c.value.toRadixString(16).substring(2).toUpperCase()}');
        },
        child: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: c,
            shape: BoxShape.circle,
            border: Border.all(color: _selectedColor == c ? widget.themeColor : Colors.transparent, width: 3)
          ),
          child: _selectedColor == c ? const Icon(Icons.check, color: Colors.white, size: 20) : null,
        ),
      )).toList(),
    );
  }
}

class _MobileInteractiveDateOnly extends StatefulWidget {
  final Function(String) onChanged;
  const _MobileInteractiveDateOnly({Key? key, required this.onChanged}) : super(key: key);
  @override
  __MobileInteractiveDateOnlyState createState() => __MobileInteractiveDateOnlyState();
}

class __MobileInteractiveDateOnlyState extends State<_MobileInteractiveDateOnly> {
  DateTime? _selectedDate;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final date = await showDatePicker(
          context: context, 
          initialDate: DateTime.now(), 
          firstDate: DateTime(2000), 
          lastDate: DateTime(2100)
        );
        if (date != null) {
          setState(() => _selectedDate = date);
          widget.onChanged('${date.toLocal()}'.split(' ')[0]);
        }
      },
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        filled: true,
        fillColor: Colors.grey.shade50,
        hintText: _selectedDate == null ? 'Select Date' : '${_selectedDate!.toLocal()}'.split(' ')[0],
        suffixIcon: const Icon(Icons.date_range),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      )
    );
  }
}

class _MobileInteractiveTimeOnly extends StatefulWidget {
  final Function(String) onChanged;
  const _MobileInteractiveTimeOnly({Key? key, required this.onChanged}) : super(key: key);
  @override
  __MobileInteractiveTimeOnlyState createState() => __MobileInteractiveTimeOnlyState();
}

class __MobileInteractiveTimeOnlyState extends State<_MobileInteractiveTimeOnly> {
  TimeOfDay? _selectedTime;
  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () async {
        final time = await showTimePicker(
          context: context, 
          initialTime: TimeOfDay.now()
        );
        if (time != null) {
          setState(() => _selectedTime = time);
          widget.onChanged(time.format(context));
        }
      },
      decoration: InputDecoration(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
        filled: true,
        fillColor: Colors.grey.shade50,
        hintText: _selectedTime == null ? 'Select Time' : _selectedTime!.format(context),
        suffixIcon: const Icon(Icons.access_time),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      )
    );
  }
}
