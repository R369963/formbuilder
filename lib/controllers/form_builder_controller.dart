import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../models/form_models.dart';
import 'dashboard_controller.dart';

class FormBuilderController extends GetxController {
  // Main form state
  final Rx<FormModel> form = FormModel().obs;
  
  // Track selected question or section for property editing
  final Rx<String?> selectedElementId = Rx<String?>(null);

  // Active editing language
  final RxString currentEditingLanguage = 'en'.obs;

  @override
  void onInit() {
    super.onInit();
    // Sync to Dashboard automatically
    ever(form, (val) {
      if (Get.isRegistered<DashboardController>()) {
        Get.find<DashboardController>().saveForm(val as FormModel);
      }
    });
  }

  void initForm(FormModel initialForm) {
    form.value = initialForm;
    currentEditingLanguage.value = initialForm.defaultLanguage;
    selectedElementId.value = null;
  }

  // Helper to get active section index
  int _getSectionIndexForQuestion(String questionId) {
    for (int i = 0; i < form.value.sections.length; i++) {
      if (form.value.sections[i].questions.any((q) => q.id == questionId)) {
        return i;
      }
    }
    return -1;
  }

  // Question Management
  void addQuestion(QuestionType type, {String? sectionId}) {
    final currentForm = form.value;
    int sectionIndex = 0;
    
    if (sectionId != null) {
      sectionIndex = currentForm.sections.indexWhere((s) => s.id == sectionId);
      if (sectionIndex == -1) sectionIndex = 0;
    } else if (selectedElementId.value != null) {
      // Try to add it to the same section as the currently selected question
      int potentialSectionIndex = _getSectionIndexForQuestion(selectedElementId.value!);
      if (potentialSectionIndex != -1) {
        sectionIndex = potentialSectionIndex;
      }
    }

    QuestionModel newQuestion = QuestionModel(type: type, title: 'Question');
    
    // Add default options for choice based types
    if (type == QuestionType.multipleChoice || type == QuestionType.dropdown) {
      newQuestion = newQuestion.copyWith(options: [QuestionOption(label: 'Option 1', value: 'Option 1')]);
    }

    // Insert to section
    final updatedSections = List<FormSectionModel>.from(currentForm.sections);
    final targetSection = updatedSections[sectionIndex];
    
    updatedSections[sectionIndex] = targetSection.copyWith(
      questions: [...targetSection.questions, newQuestion]
    );

    form.value = currentForm.copyWith(sections: updatedSections);
    selectedElementId.value = newQuestion.id;
  }

  void duplicateQuestion(String questionId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final originalQuestion = section.questions[qIndex];
        final clonedQuestion = originalQuestion.copyWith(id: const Uuid().v4());
        
        final updatedQuestions = List<QuestionModel>.from(section.questions)..insert(qIndex + 1, clonedQuestion);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        selectedElementId.value = clonedQuestion.id;
        return;
      }
    }
  }

  void deleteQuestion(String questionId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final updatedQuestions = List<QuestionModel>.from(section.questions)..removeAt(qIndex);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        
        if (selectedElementId.value == questionId) {
          selectedElementId.value = null; // Deselect if deleted
        }
        return;
      }
    }
  }

  // Update question properties
  void updateQuestionProperty<T>(String questionId, String property, T value) {
    final currentForm = form.value;
    final String editLang = currentEditingLanguage.value;
    final bool isDefaultLang = editLang == currentForm.defaultLanguage;

    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        QuestionModel updatedQuestion = question;
        
        switch (property) {
          case 'title':
            if (isDefaultLang) {
              updatedQuestion = question.copyWith(title: value as String);
            } else {
              final newTranslations = Map<String, String>.from(question.titleTranslations);
              newTranslations[editLang] = value as String;
              updatedQuestion = question.copyWith(titleTranslations: newTranslations);
            }
            break;
          case 'description':
            if (isDefaultLang) {
              updatedQuestion = question.copyWith(description: value as String);
            } else {
              final newTranslations = Map<String, String>.from(question.descriptionTranslations);
              newTranslations[editLang] = value as String;
              updatedQuestion = question.copyWith(descriptionTranslations: newTranslations);
            }
            break;
          case 'isRequired':
            updatedQuestion = question.copyWith(isRequired: value as bool);
            break;
        }

        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  // Options Management
  void addOption(String questionId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final newOptionNumber = question.options.length + 1;
        final newOption = QuestionOption(label: 'Option $newOptionNumber', value: 'Option $newOptionNumber');
        
        final updatedQuestion = question.copyWith(options: [...question.options, newOption]);
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  void updateOption(String questionId, String optionId, String newLabel) {
    final currentForm = form.value;
    final String editLang = currentEditingLanguage.value;
    final bool isDefaultLang = editLang == currentForm.defaultLanguage;

    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final optIndex = question.options.indexWhere((o) => o.id == optionId);
        
        if (optIndex != -1) {
          final updatedOptions = List<QuestionOption>.from(question.options);
          
          if (isDefaultLang) {
            updatedOptions[optIndex] = updatedOptions[optIndex].copyWith(label: newLabel, value: newLabel);
          } else {
            final newTranslations = Map<String, String>.from(updatedOptions[optIndex].labelTranslations);
            newTranslations[editLang] = newLabel;
            updatedOptions[optIndex] = updatedOptions[optIndex].copyWith(labelTranslations: newTranslations);
          }
          
          final updatedQuestion = question.copyWith(options: updatedOptions);
          final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
          final updatedSections = List<FormSectionModel>.from(currentForm.sections);
          updatedSections[i] = section.copyWith(questions: updatedQuestions);
          
          form.value = currentForm.copyWith(sections: updatedSections);
        }
        return;
      }
    }
  }

  void removeOption(String questionId, String optionId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final updatedOptions = List<QuestionOption>.from(question.options)..removeWhere((o) => o.id == optionId);
        
        final updatedQuestion = question.copyWith(options: updatedOptions);
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  // Matrix Rows Management
  void addMatrixRow(String questionId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final newRowNumber = question.matrixRows.length + 1;
        final newRow = QuestionOption(label: 'Row $newRowNumber', value: 'Row $newRowNumber');
        
        final updatedQuestion = question.copyWith(matrixRows: [...question.matrixRows, newRow]);
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  void updateMatrixRow(String questionId, String rowId, String newLabel) {
    final currentForm = form.value;
    final String editLang = currentEditingLanguage.value;
    final bool isDefaultLang = editLang == currentForm.defaultLanguage;

    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final rowIndex = question.matrixRows.indexWhere((o) => o.id == rowId);
        
        if (rowIndex != -1) {
          final updatedRows = List<QuestionOption>.from(question.matrixRows);
          
          if (isDefaultLang) {
            updatedRows[rowIndex] = updatedRows[rowIndex].copyWith(label: newLabel, value: newLabel);
          } else {
            final newTranslations = Map<String, String>.from(updatedRows[rowIndex].labelTranslations);
            newTranslations[editLang] = newLabel;
            updatedRows[rowIndex] = updatedRows[rowIndex].copyWith(labelTranslations: newTranslations);
          }
          
          final updatedQuestion = question.copyWith(matrixRows: updatedRows);
          final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
          final updatedSections = List<FormSectionModel>.from(currentForm.sections);
          updatedSections[i] = section.copyWith(questions: updatedQuestions);
          
          form.value = currentForm.copyWith(sections: updatedSections);
        }
        return;
      }
    }
  }

  void removeMatrixRow(String questionId, String rowId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final updatedRows = List<QuestionOption>.from(question.matrixRows)..removeWhere((o) => o.id == rowId);
        
        final updatedQuestion = question.copyWith(matrixRows: updatedRows);
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  // Logic Rules Management
  void addLogicRule(String questionId, LogicRule rule) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final updatedQuestion = question.copyWith(logicRules: [...question.logicRules, rule]);
        
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  void updateLogicRule(String questionId, LogicRule updatedRule) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final ruleIndex = question.logicRules.indexWhere((r) => r.id == updatedRule.id);
        
        if (ruleIndex != -1) {
          final updatedRules = List<LogicRule>.from(question.logicRules);
          updatedRules[ruleIndex] = updatedRule;
          
          final updatedQuestion = question.copyWith(logicRules: updatedRules);
          final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
          final updatedSections = List<FormSectionModel>.from(currentForm.sections);
          updatedSections[i] = section.copyWith(questions: updatedQuestions);
          
          form.value = currentForm.copyWith(sections: updatedSections);
        }
        return;
      }
    }
  }

  void removeLogicRule(String questionId, String ruleId) {
    final currentForm = form.value;
    for (int i = 0; i < currentForm.sections.length; i++) {
      final section = currentForm.sections[i];
      final qIndex = section.questions.indexWhere((q) => q.id == questionId);
      
      if (qIndex != -1) {
        final question = section.questions[qIndex];
        final updatedRules = List<LogicRule>.from(question.logicRules)..removeWhere((r) => r.id == ruleId);
        
        final updatedQuestion = question.copyWith(logicRules: updatedRules);
        final updatedQuestions = List<QuestionModel>.from(section.questions)..replaceRange(qIndex, qIndex + 1, [updatedQuestion]);
        final updatedSections = List<FormSectionModel>.from(currentForm.sections);
        updatedSections[i] = section.copyWith(questions: updatedQuestions);
        
        form.value = currentForm.copyWith(sections: updatedSections);
        return;
      }
    }
  }

  // Reorder
  void reorderQuestions(String sectionId, int oldIndex, int newIndex) {
    final currentForm = form.value;
    final sectionIndex = currentForm.sections.indexWhere((s) => s.id == sectionId);
    if (sectionIndex == -1) return;

    final section = currentForm.sections[sectionIndex];
    final updatedQuestions = List<QuestionModel>.from(section.questions);
    
    // Adjust newIndex for ReorderableList
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    
    final item = updatedQuestions.removeAt(oldIndex);
    updatedQuestions.insert(newIndex, item);

    final updatedSections = List<FormSectionModel>.from(currentForm.sections);
    updatedSections[sectionIndex] = section.copyWith(questions: updatedQuestions);
    
    form.value = currentForm.copyWith(sections: updatedSections);
  }

  void updateFormTitle(String newTitle) {
    final currentForm = form.value;
    final String editLang = currentEditingLanguage.value;
    
    if (editLang == currentForm.defaultLanguage) {
      form.value = currentForm.copyWith(title: newTitle);
    } else {
      final newTranslations = Map<String, String>.from(currentForm.titleTranslations);
      newTranslations[editLang] = newTitle;
      form.value = currentForm.copyWith(titleTranslations: newTranslations);
    }
  }

  void updateFormDescription(String newDescription) {
    final currentForm = form.value;
    final String editLang = currentEditingLanguage.value;
    
    if (editLang == currentForm.defaultLanguage) {
      form.value = currentForm.copyWith(description: newDescription);
    } else {
      final newTranslations = Map<String, String>.from(currentForm.descriptionTranslations);
      newTranslations[editLang] = newDescription;
      form.value = currentForm.copyWith(descriptionTranslations: newTranslations);
    }
  }

  // Language Management
  void addSupportedLanguage(String langCode) {
    if (!form.value.supportedLanguages.contains(langCode)) {
      form.value = form.value.copyWith(
        supportedLanguages: [...form.value.supportedLanguages, langCode]
      );
    }
  }

  void removeSupportedLanguage(String langCode) {
    if (langCode == form.value.defaultLanguage) return; // Cannot remove default
    final updatedLangs = List<String>.from(form.value.supportedLanguages)..remove(langCode);
    form.value = form.value.copyWith(supportedLanguages: updatedLangs);
    if (currentEditingLanguage.value == langCode) {
      currentEditingLanguage.value = form.value.defaultLanguage;
    }
  }

  void togglePreviewMode(bool isTypeform) {
    form.value = form.value.copyWith(isTypeformMode: isTypeform);
  }

  void selectElement(String? id) {
    selectedElementId.value = id;
  }
}
