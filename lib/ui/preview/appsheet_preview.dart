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

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: Text(form.title, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue.shade800,
        foregroundColor: Colors.white,
        actions: [
          if (_currentIndex < form.sections.length)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: () {
                _saveData(form);
              },
              tooltip: 'Save Record',
            )
        ],
      ),
      body: _buildBody(form),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue.shade800,
        unselectedItemColor: Colors.grey,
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

  Widget _buildBody(FormModel form) {
    if (_currentIndex < form.sections.length) {
      final section = form.sections[_currentIndex];
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: section.questions.length,
        separatorBuilder: (context, index) => const SizedBox(height: 16),
        itemBuilder: (context, index) {
          final question = section.questions[index];
          return _buildQuestionCard(question);
        },
      );
    } else {
      return _buildDataDashboard(form);
    }
  }

  Widget _buildQuestionCard(QuestionModel question) {
    return Card(
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              question.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            if (question.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(question.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
            ],
            const SizedBox(height: 12),
            _buildInputForQuestion(question),
          ],
        ),
      ),
    );
  }

  Widget _buildInputForQuestion(QuestionModel question) {
    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.phone:
      case QuestionType.url:
      case QuestionType.barcode:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          onChanged: (val) => _answers[question.id] = val,
        );
      case QuestionType.number:
      case QuestionType.price:
      case QuestionType.decimal:
      case QuestionType.percent:
        return TextField(
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          onChanged: (val) => _answers[question.id] = val,
        );
      case QuestionType.longText:
        return TextField(
          maxLines: 3,
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          onChanged: (val) => _answers[question.id] = val,
        );
      case QuestionType.yesNo:
        return DropdownButtonFormField<bool>(
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: const [
            DropdownMenuItem(value: true, child: Text('Yes')),
            DropdownMenuItem(value: false, child: Text('No')),
          ],
          onChanged: (val) {
            if (val != null) _answers[question.id] = val;
          },
        );
      case QuestionType.dropdown:
      case QuestionType.multipleChoice:
        return DropdownButtonFormField<String>(
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          items: question.options.map((o) => DropdownMenuItem(value: o.value, child: Text(o.label))).toList(),
          onChanged: (val) {
            if (val != null) _answers[question.id] = val;
          },
        );
      case QuestionType.rating:
        return Row(
          children: List.generate(question.ratingScale ?? 5, (index) => const Icon(Icons.star_border, color: Colors.amber)),
        );
      case QuestionType.photo:
      case QuestionType.video:
      case QuestionType.audio:
      case QuestionType.fileUpload:
      case QuestionType.signature:
      case QuestionType.location:
        return OutlinedButton.icon(
          onPressed: () {},
          icon: Icon(_getIconForType(question.type)),
          label: Text('Capture ${question.type.name}'),
        );
      case QuestionType.date:
      case QuestionType.time:
      case QuestionType.dateTime:
        return TextField(
          readOnly: true,
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            isDense: true,
            suffixIcon: Icon(question.type == QuestionType.time ? Icons.access_time : Icons.calendar_today)
          ),
          onTap: () {},
        );
      default:
        return const Text('Unsupported input in preview');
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

  Widget _buildDataDashboard(FormModel form) {
    if (_localSubmissions.isEmpty) {
      return const Center(child: Text('No simulated records found for this app preview.'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _localSubmissions.length,
      itemBuilder: (context, index) {
        final sub = _localSubmissions[index];
        final dateStr = DateFormat('MMM dd, yyyy - hh:mm a').format(sub.createdAt);
        
        // Extract the first answer to display as a title
        String title = 'Record #${_localSubmissions.length - index}';
        if (sub.answers.isNotEmpty) {
          title = '${sub.answers.keys.first}: ${sub.answers.values.first}';
        }

        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: const Icon(Icons.data_usage, color: Colors.blue),
            ),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('Submitted: $dateStr\nBy: ${sub.userId}'),
            isThreeLine: true,
            onTap: () {
              Get.dialog(
                AlertDialog(
                  title: const Text('Record Details (Preview)'),
                  content: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: sub.answers.entries.map<Widget>((e) => Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text('${e.key}: ${e.value}'),
                      )).toList(),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Get.back(), child: const Text('Close'))
                  ],
                )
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
    
    // Map UUID question IDs to human-readable question titles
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
      // Navigate to the Data dashboard tab
      _currentIndex = form.sections.length; 
    });

    AppSnackbar.show(
      'Success [Preview Mode]', 
      'Simulated record saved successfully! (Not pushed to production database)', 
      backgroundColor: Colors.green.shade600, 
      colorText: Colors.white,
      snackPosition: SnackPosition.BOTTOM
    );
  }
}
