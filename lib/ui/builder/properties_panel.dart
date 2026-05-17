import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/form_builder_controller.dart';
import '../../models/form_models.dart';
import 'logic_editor_dialog.dart';

class PropertiesPanel extends StatelessWidget {
  const PropertiesPanel({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.find();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final selectedId = controller.selectedElementId.value;
      if (selectedId == null) {
        return Container(
          width: 300,
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Select an element to edit properties',
                textAlign: TextAlign.center,
                style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey),
              ),
            ),
          ),
        );
      }

      // Find the question
      QuestionModel? selectedQuestion;
      for (var section in controller.form.value.sections) {
        for (var q in section.questions) {
          if (q.id == selectedId) {
            selectedQuestion = q;
            break;
          }
        }
      }

      if (selectedQuestion == null) {
        return Container(
          width: 300,
          color: isDark ? const Color(0xFF1E293B) : Colors.white,
        );
      }

      final String currentLang = controller.currentEditingLanguage.value;
      final String defaultLang = controller.form.value.defaultLanguage;
      final bool isTranslating = currentLang != defaultLang;

      final Color labelColor = isDark ? const Color(0xFF94A3B8) : Colors.black87;
      final Color inputTextColor = isDark ? Colors.white : Colors.black87;
      final InputBorder inputBorder = OutlineInputBorder(
        borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      );
      final InputBorder focusedBorder = OutlineInputBorder(
        borderSide: const BorderSide(color: Colors.indigoAccent, width: 2),
        borderRadius: BorderRadius.circular(8),
      );

      return Container(
        width: 300,
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: isDark ? const Color(0xFF0F172A) : Colors.blue.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Properties',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, size: 20, color: isDark ? const Color(0xFF94A3B8) : Colors.grey),
                    onPressed: () => controller.selectElement(null),
                  )
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      Text('Question Title', style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
                      if (isTranslating)
                        _buildLangBadge(currentLang, isDark),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('title_${selectedId}_$currentLang'),
                    initialValue: isTranslating
                        ? (selectedQuestion.titleTranslations[currentLang] ?? '')
                        : selectedQuestion.title,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'title', val),
                    style: TextStyle(color: inputTextColor),
                    decoration: InputDecoration(
                      border: inputBorder,
                      enabledBorder: inputBorder,
                      focusedBorder: focusedBorder,
                      filled: isDark,
                      fillColor: isDark ? const Color(0xFF0F172A) : null,
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      Text('Description', style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
                      if (isTranslating)
                        _buildLangBadge(currentLang, isDark),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('desc_${selectedId}_$currentLang'),
                    initialValue: isTranslating
                        ? (selectedQuestion.descriptionTranslations[currentLang] ?? '')
                        : selectedQuestion.description,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'description', val),
                    style: TextStyle(color: inputTextColor),
                    decoration: InputDecoration(
                      border: inputBorder,
                      enabledBorder: inputBorder,
                      focusedBorder: focusedBorder,
                      filled: isDark,
                      fillColor: isDark ? const Color(0xFF0F172A) : null,
                    ),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    title: Text('Required Field', style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
                    value: selectedQuestion.isRequired,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'isRequired', val),
                    contentPadding: EdgeInsets.zero,
                    activeColor: Colors.indigoAccent,
                  ),

                  // Options for choice types
                  if (selectedQuestion.type == QuestionType.multipleChoice ||
                      selectedQuestion.type == QuestionType.dropdown ||
                      selectedQuestion.type == QuestionType.matrix) ...[
                    const SizedBox(height: 16),
                    Text(
                      selectedQuestion.type == QuestionType.matrix ? 'Columns / Scale Options' : 'Options',
                      style: TextStyle(fontWeight: FontWeight.bold, color: labelColor),
                    ),
                    const SizedBox(height: 8),
                    ...selectedQuestion.options.map((opt) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('opt_${opt.id}_$currentLang'),
                              initialValue: isTranslating
                                  ? (opt.labelTranslations[currentLang] ?? '')
                                  : opt.label,
                              onChanged: (val) => controller.updateOption(selectedId, opt.id, val),
                              style: TextStyle(color: inputTextColor),
                              decoration: InputDecoration(
                                border: inputBorder,
                                enabledBorder: inputBorder,
                                focusedBorder: focusedBorder,
                                isDense: true,
                                filled: isDark,
                                fillColor: isDark ? const Color(0xFF0F172A) : null,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => controller.removeOption(selectedId, opt.id),
                          )
                        ],
                      ),
                    )).toList(),
                    TextButton.icon(
                      onPressed: () => controller.addOption(selectedId),
                      icon: const Icon(Icons.add, color: Colors.indigoAccent),
                      label: Text('Add Option', style: TextStyle(color: isDark ? Colors.indigoAccent : Colors.indigo)),
                    )
                  ],

                  if (selectedQuestion.type == QuestionType.matrix) ...[
                    const SizedBox(height: 16),
                    Text('Rows', style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
                    const SizedBox(height: 8),
                    ...selectedQuestion.matrixRows.map((rowOpt) => Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: ValueKey('row_${rowOpt.id}_$currentLang'),
                              initialValue: isTranslating
                                  ? (rowOpt.labelTranslations[currentLang] ?? '')
                                  : rowOpt.label,
                              onChanged: (val) => controller.updateMatrixRow(selectedId, rowOpt.id, val),
                              style: TextStyle(color: inputTextColor),
                              decoration: InputDecoration(
                                border: inputBorder,
                                enabledBorder: inputBorder,
                                focusedBorder: focusedBorder,
                                isDense: true,
                                filled: isDark,
                                fillColor: isDark ? const Color(0xFF0F172A) : null,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.remove_circle, color: Colors.red),
                            onPressed: () => controller.removeMatrixRow(selectedId, rowOpt.id),
                          )
                        ],
                      ),
                    )).toList(),
                    TextButton.icon(
                      onPressed: () => controller.addMatrixRow(selectedId),
                      icon: const Icon(Icons.add, color: Colors.indigoAccent),
                      label: Text('Add Row', style: TextStyle(color: isDark ? Colors.indigoAccent : Colors.indigo)),
                    )
                  ],
                  const SizedBox(height: 24),
                  Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                  const SizedBox(height: 16),
                  Text('Advanced', style: TextStyle(fontWeight: FontWeight.bold, color: labelColor)),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => LogicEditorDialog(questionId: selectedId),
                      );
                    },
                    icon: const Icon(Icons.alt_route),
                    label: Text('Edit Logic (${selectedQuestion.logicRules.length} rules)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? const Color(0xFF2D1B4E) : Colors.purple.shade50,
                      foregroundColor: isDark ? Colors.purpleAccent : Colors.purple.shade700,
                      elevation: 0,
                    ),
                  )
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildLangBadge(String currentLang, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade100,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          currentLang.toUpperCase(),
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.indigoAccent : Colors.blue,
          ),
        ),
      ),
    );
  }
}
