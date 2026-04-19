import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../models/form_models.dart';
import '../../models/submission_model.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/submission_controller.dart';

class MobileFormFiller extends StatefulWidget {
  final FormModel form;
  const MobileFormFiller({Key? key, required this.form}) : super(key: key);

  @override
  State<MobileFormFiller> createState() => _MobileFormFillerState();
}

class _MobileFormFillerState extends State<MobileFormFiller> {
  final Map<String, dynamic> _answers = {};
  final AuthController _auth = Get.find<AuthController>();
  final SubmissionController _subController = Get.find<SubmissionController>();

  void _submit() {
    final user = _auth.currentUser.value;
    if (user == null) {
      Get.snackbar('Error', 'Not logged in');
      return;
    }

    final submission = FormSubmission(
      id: const Uuid().v4(),
      formId: widget.form.id!,
      userId: user.uid,
      companyId: user.companyId ?? 'unknown',
      answers: _answers,
      createdAt: DateTime.now(),
    );

    _subController.submitForm(submission);
    Get.back(); // close form filler
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.form.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.form.description, style: const TextStyle(fontSize: 16, color: Colors.grey)),
            const SizedBox(height: 24),
            ..._buildQuestions(),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16), backgroundColor: Colors.blue, foregroundColor: Colors.white),
              child: const Text('Submit Form', style: TextStyle(fontSize: 18)),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildQuestions() {
    List<Widget> children = [];
    for (var section in widget.form.sections) {
      for (var question in section.questions) {
        children.add(_buildQuestionWidget(question));
        children.add(const SizedBox(height: 24));
      }
    }
    return children;
  }

  Widget _buildQuestionWidget(QuestionModel question) {
    return Card(
      elevation: 0,
       shape: RoundedRectangleBorder(side: BorderSide(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(8)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.black87),
                children: [
                  TextSpan(text: question.title),
                  if (question.isRequired)
                    const TextSpan(text: ' *', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
            if (question.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(question.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
            ],
            const SizedBox(height: 16),
            _buildInputForType(question),
          ],
        ),
      ),
    );
  }

  Widget _buildInputForType(QuestionModel question) {
    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
      case QuestionType.phone:
      case QuestionType.fileUpload:
        return TextField(
          decoration: const InputDecoration(border: OutlineInputBorder(), isDense: true),
          onChanged: (val) => _answers[question.id] = val,
        );
        
      case QuestionType.address:
        return TextField(
          maxLines: 4,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          onChanged: (val) => _answers[question.id] = val,
        );

      case QuestionType.multipleChoice:
        return Column(
          children: question.options.map((opt) => RadioListTile(
            value: opt.value,
            groupValue: _answers[question.id],
            title: Text(opt.label),
            onChanged: (val) {
              setState(() => _answers[question.id] = val);
            },
            contentPadding: EdgeInsets.zero,
          )).toList(),
        );

      // Implement other types as basic placeholders for the demo
      default:
        return TextField(
           decoration: InputDecoration(
             border: const OutlineInputBorder(),
             hintText: 'Input for ${question.type.name}',
             isDense: true,
           ),
           onChanged: (val) => _answers[question.id] = val,
        );
    }
  }
}
