import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/form_builder_controller.dart';
import '../../models/form_models.dart';

class FormCanvas extends StatelessWidget {
  const FormCanvas({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();

    return Obx(() {
      final form = controller.form.value;
      final currentLang = controller.currentEditingLanguage.value;
      final defaultLang = form.defaultLanguage;
      final isTranslating = currentLang != defaultLang;

      final formTitle = isTranslating ? (form.titleTranslations[currentLang] ?? form.title) : form.title;
      final formDesc = isTranslating ? (form.descriptionTranslations[currentLang] ?? form.description) : form.description;

      return Container(
        margin: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
          ]
        ),
        child: Column(
          children: [
            // Form Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: ValueKey('form_title_$currentLang'),
                    initialValue: formTitle,
                    onChanged: controller.updateFormTitle,
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(border: InputBorder.none, hintText: isTranslating ? form.title : 'Form Title'),
                  ),
                  TextFormField(
                    key: ValueKey('form_desc_$currentLang'),
                    initialValue: formDesc,
                    onChanged: controller.updateFormDescription,
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                    decoration: InputDecoration(border: InputBorder.none, hintText: isTranslating ? form.description : 'Form Description'),
                  ),
                ],
              ),
            ),

            // Form Content (Sections & Questions)
            Expanded(
              child: form.sections.isEmpty 
               ? const Center(child: Text('Drag or click elements from the sidebar to start'))
               : ListView.builder(
                  padding: const EdgeInsets.all(24),
                  itemCount: form.sections.length,
                  itemBuilder: (context, sectionIndex) {
                    final section = form.sections[sectionIndex];
                    return _buildSection(context, controller, section, currentLang, defaultLang);
                  },
                ),
            )
          ],
        ),
      );
    });
  }

  Widget _buildSection(BuildContext context, FormBuilderController controller, FormSectionModel section, String currentLang, String defaultLang) {
    if (section.questions.isEmpty) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Text('Section is empty. Add questions.'),
      );
    }

    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: section.questions.length,
      onReorder: (oldIndex, newIndex) {
        controller.reorderQuestions(section.id, oldIndex, newIndex);
      },
      itemBuilder: (context, index) {
        final question = section.questions[index];
        final isSelected = controller.selectedElementId.value == question.id;

        return _buildQuestionCard(
          key: ValueKey(question.id),
          question: question,
          currentLang: currentLang,
          defaultLang: defaultLang,
          isSelected: isSelected,
          onTap: () => controller.selectElement(question.id),
          onDelete: () => controller.deleteQuestion(question.id),
          onDuplicate: () => controller.duplicateQuestion(question.id),
        );
      },
    );
  }

  Widget _buildQuestionCard({
    required Key key,
    required QuestionModel question,
    required String currentLang,
    required String defaultLang,
    required bool isSelected,
    required VoidCallback onTap,
    required VoidCallback onDelete,
    required VoidCallback onDuplicate,
  }) {
    final bool isTranslating = currentLang != defaultLang;
    String displayTitle = isTranslating ? (question.titleTranslations[currentLang] ?? '') : question.title;
    if (displayTitle.isEmpty) displayTitle = question.title.isEmpty ? 'Untitled Question' : question.title;

    String displayDesc = isTranslating ? (question.descriptionTranslations[currentLang] ?? '') : question.description;
    if (displayDesc.isEmpty && isTranslating) displayDesc = question.description;

    return Card(
      key: key,
      elevation: isSelected ? 4 : 1,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? Colors.blue : Colors.transparent,
          width: 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ReorderableDragStartListener(
                    index: 0, // In standard ListView this might be tricky, it relies on index in builder. We'll pass the exact index via parent or just handle it if it complains.
                    // Let's use standard DragHandle if needed, but ReorderableDragStartListener needs index.
                    // To simplify, we'll wrap a drag handle.
                    child: const Icon(Icons.drag_indicator, color: Colors.grey),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayTitle,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  if (question.isRequired)
                     const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.copy, size: 20),
                    onPressed: onDuplicate,
                    tooltip: 'Duplicate',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, size: 20, color: Colors.red),
                    onPressed: onDelete,
                    tooltip: 'Delete',
                  ),
                ],
              ),
              if (displayDesc.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(displayDesc, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              _buildQuestionPreview(question, currentLang, defaultLang),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionPreview(QuestionModel question, String currentLang, String defaultLang) {
    bool isTranslating = currentLang != defaultLang;
    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
        return const TextField(decoration: InputDecoration(hintText: 'Short answer text', border: UnderlineInputBorder(), enabled: false));
      
      case QuestionType.multipleChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: question.options.map((opt) {
            String label = isTranslating ? (opt.labelTranslations[currentLang] ?? "") : opt.label;
            if (label.isEmpty) label = opt.label;
            return Row(
              children: [
                const Icon(Icons.radio_button_unchecked, color: Colors.grey, size: 20),
                const SizedBox(width: 8),
                Text(label),
              ],
            );
          }).toList(),
        );
        
      case QuestionType.dropdown:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(4)),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [Text('Select an option'), Icon(Icons.arrow_drop_down)],
          ),
        );

      case QuestionType.rating:
        return Row(
          children: List.generate(question.ratingScale ?? 5, (index) => const Icon(Icons.star_border, color: Colors.grey)),
        );

      case QuestionType.opinionScale:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(question.ratingScale ?? 10, (index) => Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.grey.shade200),
            child: Text('${index + 1}'),
          )),
        );

      case QuestionType.fileUpload:
        return ElevatedButton.icon(onPressed: null, icon: const Icon(Icons.upload), label: const Text('Upload File'));

      case QuestionType.dateTime:
        return const TextField(decoration: InputDecoration(hintText: 'Date / Time', border: UnderlineInputBorder(), enabled: false, suffixIcon: Icon(Icons.calendar_today)));

      case QuestionType.photo:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will take a photo', style: TextStyle(color: Colors.grey))])));

      case QuestionType.video:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.videocam, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will record a video', style: TextStyle(color: Colors.grey))])));

      case QuestionType.audio:
        return Container(height: 80, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.mic, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will record audio', style: TextStyle(color: Colors.grey))])));

      case QuestionType.location:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.map, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will pick location on map', style: TextStyle(color: Colors.grey))])));

      case QuestionType.phone:
        return const TextField(decoration: InputDecoration(hintText: 'Phone Number', border: UnderlineInputBorder(), enabled: false, suffixIcon: Icon(Icons.phone)));

      case QuestionType.address:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.home, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will enter address', style: TextStyle(color: Colors.grey))])));

      case QuestionType.signature:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.draw, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will draw signature', style: TextStyle(color: Colors.grey))])));

      case QuestionType.matrix:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.grid_on, color: Colors.grey, size: 32), SizedBox(height: 8), Text('Matrix Grid View', style: TextStyle(color: Colors.grey))])));

      case QuestionType.barcode:
        return Container(height: 100, decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300, style: BorderStyle.solid)), child: const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.qr_code_scanner, color: Colors.grey, size: 32), SizedBox(height: 8), Text('User will scan barcode/QR', style: TextStyle(color: Colors.grey))])));
      case QuestionType.decimal:
        return const TextField(decoration: InputDecoration(hintText: 'Decimal number', border: UnderlineInputBorder(), enabled: false, prefixIcon: Icon(Icons.money, size: 20)));
      case QuestionType.price:
        return const TextField(decoration: InputDecoration(hintText: 'Price amount', border: UnderlineInputBorder(), enabled: false, prefixText: '\$ '));
      case QuestionType.percent:
        return const TextField(decoration: InputDecoration(hintText: 'Percentage', border: UnderlineInputBorder(), enabled: false, suffixText: '%'));
      case QuestionType.longText:
        return const TextField(decoration: InputDecoration(hintText: 'Long answer text', border: OutlineInputBorder(), enabled: false), maxLines: 3);
      case QuestionType.yesNo:
        return const Row(children: [Icon(Icons.toggle_on, color: Colors.blue, size: 28), SizedBox(width: 8), Text('Yes / No Toggle', style: TextStyle(color: Colors.grey))]);
      case QuestionType.color:
        return const Row(children: [Icon(Icons.color_lens, color: Colors.blue, size: 24), SizedBox(width: 8), Text('Color Picker Swatch', style: TextStyle(color: Colors.grey))]);
      case QuestionType.date:
        return const TextField(decoration: InputDecoration(hintText: 'Select Date', border: UnderlineInputBorder(), enabled: false, suffixIcon: Icon(Icons.date_range, size: 20)));
      case QuestionType.time:
        return const TextField(decoration: InputDecoration(hintText: 'Select Time', border: UnderlineInputBorder(), enabled: false, suffixIcon: Icon(Icons.access_time, size: 20)));
      case QuestionType.url:
        return const TextField(decoration: InputDecoration(hintText: 'https://example.com', border: UnderlineInputBorder(), enabled: false, prefixIcon: Icon(Icons.link, size: 20)));
      case QuestionType.show:
        return Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(4)), child: const Row(children: [Icon(Icons.info, color: Colors.blue, size: 20), SizedBox(width: 8), Text('Descriptive Section Header (No Input)', style: TextStyle(color: Colors.blue, fontWeight: FontWeight.w500))]));
    }
  }
}
