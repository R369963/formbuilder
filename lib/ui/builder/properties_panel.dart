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

    return Obx(() {
      final selectedId = controller.selectedElementId.value;
      if (selectedId == null) {
        return Container(
          width: 300,
          color: Colors.white,
          child: const Center(
            child: Text('Select an element to edit properties', style: TextStyle(color: Colors.grey)),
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
        return Container(width: 300, color: Colors.white);
      }

      final String currentLang = controller.currentEditingLanguage.value;
      final String defaultLang = controller.form.value.defaultLanguage;
      final bool isTranslating = currentLang != defaultLang;

      return Container(
        width: 300,
        color: Colors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Properties', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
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
                      const Text('Question Title', style: TextStyle(fontWeight: FontWeight.bold)),
                      if (isTranslating)
                        _buildLangBadge(currentLang),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('title_${selectedId}_$currentLang'),
                    initialValue: isTranslating 
                        ? (selectedQuestion.titleTranslations[currentLang] ?? '') 
                        : selectedQuestion.title,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'title', val),
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),

                  Row(
                    children: [
                      const Text('Description', style: TextStyle(fontWeight: FontWeight.bold)),
                      if (isTranslating)
                        _buildLangBadge(currentLang),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: ValueKey('desc_${selectedId}_$currentLang'),
                    initialValue: isTranslating 
                        ? (selectedQuestion.descriptionTranslations[currentLang] ?? '') 
                        : selectedQuestion.description,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'description', val),
                    decoration: const InputDecoration(border: OutlineInputBorder()),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    title: const Text('Required Field', style: TextStyle(fontWeight: FontWeight.bold)),
                    value: selectedQuestion.isRequired,
                    onChanged: (val) => controller.updateQuestionProperty(selectedId, 'isRequired', val),
                    contentPadding: EdgeInsets.zero,
                  ),

                  // Options for choice types
                  if (selectedQuestion.type == QuestionType.multipleChoice || 
                      selectedQuestion.type == QuestionType.dropdown ||
                      selectedQuestion.type == QuestionType.matrix) ...[
                    const SizedBox(height: 16),
                    Text(selectedQuestion.type == QuestionType.matrix ? 'Columns / Scale Options' : 'Options', style: const TextStyle(fontWeight: FontWeight.bold)),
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
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true,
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
                      icon: const Icon(Icons.add),
                      label: const Text('Add Option'),
                    )
                  ],

                  if (selectedQuestion.type == QuestionType.matrix) ...[
                    const SizedBox(height: 16),
                    const Text('Rows', style: TextStyle(fontWeight: FontWeight.bold)),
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
                              decoration: const InputDecoration(
                                border: OutlineInputBorder(),
                                isDense: true,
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
                      icon: const Icon(Icons.add),
                      label: const Text('Add Row'),
                    )
                  ],
                  const SizedBox(height: 24),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text('Advanced', style: TextStyle(fontWeight: FontWeight.bold)),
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
                      backgroundColor: Colors.purple.shade50,
                      foregroundColor: Colors.purple.shade700,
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

  Widget _buildLangBadge(String currentLang) {
    return Padding(
      padding: const EdgeInsets.only(left: 8.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(color: Colors.blue.shade100, borderRadius: BorderRadius.circular(4)),
        child: Text(currentLang.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.blue)),
      ),
    );
  }
}
