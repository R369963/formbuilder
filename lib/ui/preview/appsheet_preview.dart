import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/form_models.dart';
import '../../controllers/form_builder_controller.dart';
import 'package:intl/intl.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';
import 'package:uuid/uuid.dart';
import '../../models/submission_model.dart';
import '../../controllers/auth_controller.dart';

class AppSheetPreview extends StatefulWidget {
  const AppSheetPreview({Key? key}) : super(key: key);

  @override
  State<AppSheetPreview> createState() => _AppSheetPreviewState();
}

class _AppSheetPreviewState extends State<AppSheetPreview> {
  int _currentIndex = 0;
  final Map<String, dynamic> _answers = {};
  final List<FormSubmission> _localSubmissions = [];

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();
    final form = controller.form.value;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          form.title,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.blue.shade800,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_currentIndex < form.sections.length)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: () => _saveData(form),
              tooltip: 'Save Record',
            )
        ],
      ),
      body: _buildBody(form, isDark),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        selectedItemColor: isDark ? Colors.indigoAccent : Colors.blue.shade800,
        unselectedItemColor: isDark ? const Color(0xFF64748B) : Colors.grey,
        items: [
          ...form.sections.map((s) => BottomNavigationBarItem(
                icon: const Icon(Icons.article),
                label: s.title.isEmpty ? 'Section' : s.title,
              )),
          const BottomNavigationBarItem(
            icon: Icon(Icons.dashboard),
            label: 'Data',
          ),
        ],
      ),
    );
  }

  Widget _buildBody(FormModel form, bool isDark) {
    if (_currentIndex < form.sections.length) {
      final section = form.sections[_currentIndex];
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: section.questions.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final question = section.questions[index];
          return _buildQuestionCard(question, isDark);
        },
      );
    } else {
      return _buildDataDashboard(form, isDark);
    }
  }

  Widget _buildQuestionCard(QuestionModel question, bool isDark) {
    return Card(
      elevation: isDark ? 0 : 2,
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: isDark ? const BorderSide(color: Color(0xFF334155)) : BorderSide.none,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            if (question.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                question.description,
                style: TextStyle(
                  color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 12),
            _buildInputForQuestion(question, isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildInputForQuestion(QuestionModel question, bool isDark) {
    final InputDecoration fieldDecoration = InputDecoration(
      border: OutlineInputBorder(
        borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.indigoAccent, width: 2),
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      isDense: true,
      filled: isDark,
      fillColor: isDark ? const Color(0xFF0F172A) : null,
    );

    final TextStyle inputStyle = TextStyle(color: isDark ? Colors.white : Colors.black87);

    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.phone:
      case QuestionType.url:
      case QuestionType.barcode:
        return TextField(
          style: inputStyle,
          decoration: fieldDecoration,
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.number:
      case QuestionType.price:
      case QuestionType.decimal:
      case QuestionType.percent:
        return TextField(
          keyboardType: TextInputType.number,
          style: inputStyle,
          decoration: fieldDecoration,
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.longText:
        return TextField(
          maxLines: 3,
          style: inputStyle,
          decoration: fieldDecoration,
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.yesNo:
        return DropdownButtonFormField<bool>(
          decoration: fieldDecoration,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: inputStyle,
          items: [
            DropdownMenuItem(
              value: true,
              child: Text('Yes', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            ),
            DropdownMenuItem(
              value: false,
              child: Text('No', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
            ),
          ],
          onChanged: (val) {
            if (val != null) _answers[question.id] = val;
          },
        );

      case QuestionType.dropdown:
      case QuestionType.multipleChoice:
        return DropdownButtonFormField<String>(
          decoration: fieldDecoration,
          dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          style: inputStyle,
          items: question.options.map((o) => DropdownMenuItem(
            value: o.value,
            child: Text(o.label, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
          )).toList(),
          onChanged: (val) {
            if (val != null) _answers[question.id] = val;
          },
        );

      case QuestionType.rating:
        return Row(
          children: List.generate(
            question.ratingScale ?? 5,
            (index) => const Icon(Icons.star_border, color: Colors.amber),
          ),
        );

      case QuestionType.photo:
      case QuestionType.video:
      case QuestionType.audio:
      case QuestionType.fileUpload:
      case QuestionType.signature:
      case QuestionType.location:
        return OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(_getIconForType(question.type), color: isDark ? Colors.indigoAccent : Colors.indigo),
          label: Text(
            'Capture ${question.type.name}',
            style: TextStyle(color: isDark ? Colors.indigoAccent : Colors.indigo),
          ),
          style: OutlinedButton.styleFrom(
            side: BorderSide(color: isDark ? Colors.indigoAccent : Colors.indigo),
          ),
        );

      case QuestionType.date:
      case QuestionType.time:
      case QuestionType.dateTime:
        return TextField(
          readOnly: true,
          style: inputStyle,
          decoration: fieldDecoration.copyWith(
            suffixIcon: Icon(
              question.type == QuestionType.time ? Icons.access_time : Icons.calendar_today,
              color: isDark ? const Color(0xFF94A3B8) : Colors.grey,
            ),
          ),
          onTap: () {},
        );

      default:
        return Text(
          'Unsupported input in preview',
          style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : Colors.grey),
        );
    }
  }

  IconData _getIconForType(QuestionType type) {
    switch (type) {
      case QuestionType.photo: return Icons.camera_alt;
      case QuestionType.video: return Icons.videocam;
      case QuestionType.audio: return Icons.mic;
      case QuestionType.fileUpload: return Icons.attach_file;
      case QuestionType.signature: return Icons.draw;
      case QuestionType.location: return Icons.location_on;
      default: return Icons.device_unknown;
    }
  }

  Widget _buildDataDashboard(FormModel form, bool isDark) {
    if (_localSubmissions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_rounded, size: 64, color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
              const SizedBox(height: 16),
              Text(
                'No simulated records found for this app preview.',
                textAlign: TextAlign.center,
                style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _localSubmissions.length,
      itemBuilder: (context, index) {
        final sub = _localSubmissions[index];
        final dateStr = DateFormat('MMM dd, yyyy - hh:mm a').format(sub.createdAt);

        String title = 'Record #${_localSubmissions.length - index}';
        if (sub.answers.isNotEmpty) {
          title = '${sub.answers.keys.first}: ${sub.answers.values.first}';
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isDark ? const BorderSide(color: Color(0xFF334155)) : BorderSide.none,
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade100,
              child: Icon(Icons.data_usage, color: isDark ? Colors.indigoAccent : Colors.blue),
            ),
            title: Text(
              title,
              style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
            ),
            subtitle: Text(
              'Submitted: $dateStr\nBy: ${sub.userId}',
              style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600),
            ),
            isThreeLine: true,
            onTap: () {
              Get.dialog(
                AlertDialog(
                  backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  title: Text(
                    'Record Details (Preview)',
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sub.answers.entries.map<Widget>((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          '${e.key}: ${e.value}',
                          style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : Colors.black87),
                        ),
                      )).toList(),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Close', style: TextStyle(color: Colors.indigoAccent)),
                    )
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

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
        clean[entry.key] = v.toString();
      } else {
        clean[entry.key] = v.toString();
      }
    }
    return clean;
  }

  void _saveData(FormModel form) async {
    final AuthController authController = Get.find();
    final user = authController.currentUser.value;

    Map<String, String> questionTitles = {};
    for (var section in form.sections) {
      for (var question in section.questions) {
        questionTitles[question.id] = question.title;
      }
    }

    final sanitized = _sanitizeAnswers();
    final Map<String, dynamic> readableAnswers = {};
    sanitized.forEach((key, val) {
      final title = questionTitles[key] ?? key;
      readableAnswers[title] = val;
    });

    final submission = FormSubmission(
      id: const Uuid().v4(),
      formId: form.id,
      formName: form.title,
      userId: user?.email ?? 'preview_user@example.com',
      companyId: user?.companyId ?? 'preview_company',
      answers: readableAnswers,
      createdAt: DateTime.now(),
      synced: true,
    );

    setState(() {
      _localSubmissions.insert(0, submission);
      _answers.clear();
      _currentIndex = form.sections.length;
    });

    AppSnackbar.show(
      'Success [Preview Mode]',
      'Simulated record saved successfully! (Not pushed to production database)',
      backgroundColor: Colors.green.shade600,
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
