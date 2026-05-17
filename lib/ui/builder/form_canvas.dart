import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/form_builder_controller.dart';
import '../../models/form_models.dart';

class FormCanvas extends StatelessWidget {
  const FormCanvas({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: isDark ? Border.all(color: const Color(0xFF334155), width: 1) : null,
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black.withOpacity(0.3) : Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          children: [
            // Form Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    key: ValueKey('form_title_$currentLang'),
                    initialValue: formTitle,
                    onChanged: controller.updateFormTitle,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: isTranslating ? form.title : 'Form Title',
                      hintStyle: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey.shade400),
                    ),
                  ),
                  TextFormField(
                    key: ValueKey('form_desc_$currentLang'),
                    initialValue: formDesc,
                    onChanged: controller.updateFormDescription,
                    style: TextStyle(
                      fontSize: 16,
                      color: isDark ? const Color(0xFF94A3B8) : Colors.grey,
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: isTranslating ? form.description : 'Form Description',
                      hintStyle: TextStyle(color: isDark ? const Color(0xFF475569) : Colors.grey.shade400),
                    ),
                  ),
                ],
              ),
            ),

            // Form Content (Sections & Questions)
            Expanded(
              child: form.sections.isEmpty
                ? Center(
                    child: Text(
                      'Drag or click elements from the sidebar to start',
                      style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(24),
                    itemCount: form.sections.length,
                    itemBuilder: (context, sectionIndex) {
                      final section = form.sections[sectionIndex];
                      return _buildSection(context, controller, section, currentLang, defaultLang, isDark);
                    },
                  ),
            )
          ],
        ),
      );
    });
  }

  Widget _buildSection(BuildContext context, FormBuilderController controller, FormSectionModel section, String currentLang, String defaultLang, bool isDark) {
    if (section.questions.isEmpty) {
      return Container(
        height: 100,
        alignment: Alignment.center,
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          border: Border.all(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300, style: BorderStyle.solid),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          'Section is empty. Add questions.',
          style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey),
        ),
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
          isDark: isDark,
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
    required bool isDark,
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
      color: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected
              ? Colors.indigoAccent
              : (isDark ? const Color(0xFF334155) : Colors.transparent),
          width: isSelected ? 2 : 1,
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
                    index: 0,
                    child: Icon(Icons.drag_indicator, color: isDark ? const Color(0xFF475569) : Colors.grey),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayTitle,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ),
                  if (question.isRequired)
                    const Text('*', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    icon: Icon(Icons.copy, size: 20, color: isDark ? const Color(0xFF94A3B8) : Colors.grey),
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
                Text(displayDesc, style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey, fontSize: 13)),
              ],
              const SizedBox(height: 16),
              _buildQuestionPreview(question, currentLang, defaultLang, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuestionPreview(QuestionModel question, String currentLang, String defaultLang, bool isDark) {
    bool isTranslating = currentLang != defaultLang;
    final Color hintColor = isDark ? const Color(0xFF475569) : Colors.grey.shade400;
    final Color borderColor = isDark ? const Color(0xFF334155) : Colors.grey.shade300;
    final Color bgColor = isDark ? const Color(0xFF0F172A) : Colors.grey.shade100;
    final Color textColor = isDark ? const Color(0xFF94A3B8) : Colors.grey;

    InputDecoration _underlineDeco(String hint, {Widget? suffix, Widget? prefix, String? suffixText, String? prefixText}) {
      return InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: hintColor),
        border: UnderlineInputBorder(borderSide: BorderSide(color: borderColor)),
        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: borderColor)),
        enabled: false,
        suffixIcon: suffix,
        prefixIcon: prefix,
        suffixText: suffixText,
        prefixText: prefixText,
      );
    }

    Widget _mediaBox(IconData icon, String label, {double height = 100}) {
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: borderColor),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: textColor, size: 32),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(color: textColor)),
            ],
          ),
        ),
      );
    }

    switch (question.type) {
      case QuestionType.text:
      case QuestionType.email:
      case QuestionType.number:
        return TextField(
          enabled: false,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: _underlineDeco('Short answer text'),
        );

      case QuestionType.multipleChoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: question.options.map((opt) {
            String label = isTranslating ? (opt.labelTranslations[currentLang] ?? '') : opt.label;
            if (label.isEmpty) label = opt.label;
            return Row(
              children: [
                Icon(Icons.radio_button_unchecked, color: textColor, size: 20),
                const SizedBox(width: 8),
                Text(label, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
              ],
            );
          }).toList(),
        );

      case QuestionType.dropdown:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(border: Border.all(color: borderColor), borderRadius: BorderRadius.circular(4)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Select an option', style: TextStyle(color: textColor)),
              Icon(Icons.arrow_drop_down, color: textColor),
            ],
          ),
        );

      case QuestionType.rating:
        return Row(
          children: List.generate(question.ratingScale ?? 5, (index) => Icon(Icons.star_border, color: textColor)),
        );

      case QuestionType.opinionScale:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(question.ratingScale ?? 10, (index) => Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(shape: BoxShape.circle, color: isDark ? const Color(0xFF1E293B) : Colors.grey.shade200),
            child: Text('${index + 1}', style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
          )),
        );

      case QuestionType.fileUpload:
        return ElevatedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.upload),
          label: const Text('Upload File'),
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? const Color(0xFF1E293B) : null,
            foregroundColor: isDark ? const Color(0xFF94A3B8) : null,
          ),
        );

      case QuestionType.dateTime:
        return TextField(enabled: false, decoration: _underlineDeco('Date / Time', suffix: Icon(Icons.calendar_today, color: textColor)));

      case QuestionType.photo:
        return _mediaBox(Icons.camera_alt, 'User will take a photo');

      case QuestionType.video:
        return _mediaBox(Icons.videocam, 'User will record a video');

      case QuestionType.audio:
        return _mediaBox(Icons.mic, 'User will record audio', height: 80);

      case QuestionType.location:
        return _mediaBox(Icons.map, 'User will pick location on map');

      case QuestionType.phone:
        return TextField(enabled: false, decoration: _underlineDeco('Phone Number', suffix: Icon(Icons.phone, color: textColor)));

      case QuestionType.address:
        return _mediaBox(Icons.home, 'User will enter address');

      case QuestionType.signature:
        return _mediaBox(Icons.draw, 'User will draw signature');

      case QuestionType.matrix:
        return _mediaBox(Icons.grid_on, 'Matrix Grid View');

      case QuestionType.barcode:
        return _mediaBox(Icons.qr_code_scanner, 'User will scan barcode/QR');

      case QuestionType.decimal:
        return TextField(enabled: false, decoration: _underlineDeco('Decimal number', prefix: Icon(Icons.money, size: 20, color: textColor)));

      case QuestionType.price:
        return TextField(enabled: false, decoration: _underlineDeco('Price amount', prefixText: '\$ '));

      case QuestionType.percent:
        return TextField(enabled: false, decoration: _underlineDeco('Percentage', suffixText: '%'));

      case QuestionType.longText:
        return TextField(
          enabled: false,
          maxLines: 3,
          style: TextStyle(color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            hintText: 'Long answer text',
            hintStyle: TextStyle(color: hintColor),
            border: OutlineInputBorder(borderSide: BorderSide(color: borderColor)),
            enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: borderColor)),
          ),
        );

      case QuestionType.yesNo:
        return Row(
          children: [
            const Icon(Icons.toggle_on, color: Colors.blue, size: 28),
            const SizedBox(width: 8),
            Text('Yes / No Toggle', style: TextStyle(color: textColor)),
          ],
        );

      case QuestionType.color:
        return Row(
          children: [
            const Icon(Icons.color_lens, color: Colors.blue, size: 24),
            const SizedBox(width: 8),
            Text('Color Picker Swatch', style: TextStyle(color: textColor)),
          ],
        );

      case QuestionType.date:
        return TextField(enabled: false, decoration: _underlineDeco('Select Date', suffix: Icon(Icons.date_range, size: 20, color: textColor)));

      case QuestionType.time:
        return TextField(enabled: false, decoration: _underlineDeco('Select Time', suffix: Icon(Icons.access_time, size: 20, color: textColor)));

      case QuestionType.url:
        return TextField(enabled: false, decoration: _underlineDeco('https://example.com', prefix: Icon(Icons.link, size: 20, color: textColor)));

      case QuestionType.show:
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF0C1A2E) : Colors.blue.shade50,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            children: [
              Icon(Icons.info, color: isDark ? Colors.indigoAccent : Colors.blue, size: 20),
              const SizedBox(width: 8),
              Text(
                'Descriptive Section Header (No Input)',
                style: TextStyle(color: isDark ? Colors.indigoAccent : Colors.blue, fontWeight: FontWeight.w500),
              ),
            ],
          ),
        );
    }
  }
}
