import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import '../../models/form_models.dart';
import '../../controllers/form_builder_controller.dart';

class LogicEditorDialog extends StatefulWidget {
  final String questionId;
  const LogicEditorDialog({super.key, required this.questionId});

  @override
  State<LogicEditorDialog> createState() => _LogicEditorDialogState();
}

class _LogicEditorDialogState extends State<LogicEditorDialog> {
  final FormBuilderController controller = Get.find();

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 800,
        height: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Logic Rules Builder', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                CloseButton(onPressed: () => Navigator.pop(context)),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Add rules to change the flow of your form or calculate scores based on answers.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 24),
            Expanded(
              child: Obx(() {
                final form = controller.form.value;
                QuestionModel? question;
                for (var section in form.sections) {
                  for (var q in section.questions) {
                    if (q.id == widget.questionId) {
                      question = q;
                      break;
                    }
                  }
                }

                if (question == null) return const Center(child: Text('Question not found'));

                if (question.logicRules.isEmpty) {
                  return const Center(child: Text('No logic rules applied yet.', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)));
                }

                return ListView.separated(
                  itemCount: question.logicRules.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return _LogicRuleCard(
                      rule: question!.logicRules[index],
                      questionId: widget.questionId,
                      form: form,
                      controller: controller,
                    );
                  },
                );
              }),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                final newRule = LogicRule(
                  id: const Uuid().v4(),
                  questionId: widget.questionId,
                  condition: LogicCondition.equals,
                  targetValue: '',
                  action: LogicAction.jumpToQuestion,
                  actionTargetId: '',
                );
                controller.addLogicRule(widget.questionId, newRule);
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Logic Rule'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LogicRuleCard extends StatelessWidget {
  final LogicRule rule;
  final String questionId;
  final FormModel form;
  final FormBuilderController controller;

  const _LogicRuleCard({
    required this.rule,
    required this.questionId,
    required this.form,
    required this.controller,
  });

  List<DropdownMenuItem<String>> _getTargetOptions() {
    List<DropdownMenuItem<String>> options = [];
    if (rule.action == LogicAction.jumpToSection) {
      for (int i = 0; i < form.sections.length; i++) {
        options.add(DropdownMenuItem(value: form.sections[i].id, child: Text('Section ${i + 1}: ${form.sections[i].title}')));
      }
    } else if (rule.action == LogicAction.jumpToQuestion || rule.action == LogicAction.showQuestion || rule.action == LogicAction.hideQuestion) {
      for (var section in form.sections) {
        for (var q in section.questions) {
          if (q.id != questionId) {
            String title = q.title.isEmpty ? 'Untitled Question' : q.title;
            options.add(DropdownMenuItem(value: q.id, child: Text(title)));
          }
        }
      }
    }
    return options;
  }

  @override
  Widget build(BuildContext context) {
    bool requiresTargetId = rule.action != LogicAction.addScore;
    bool requiresScore = rule.action == LogicAction.addScore;
    
    // Ensure the current actionTargetId exists in the list of options, if not default to the first one or null
    List<DropdownMenuItem<String>> targetOptions = _getTargetOptions();
    String? validTargetId = rule.actionTargetId;
    if (requiresTargetId && targetOptions.isNotEmpty) {
      if (!targetOptions.any((opt) => opt.value == validTargetId)) {
        validTargetId = targetOptions.first.value;
        // Schedule microtask to update the rule with valid target to prevent dropdown errors
        Future.microtask(() => controller.updateLogicRule(questionId, rule.copyWith(actionTargetId: validTargetId ?? '')));
      }
    } else {
      validTargetId = null;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('IF', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => controller.removeLogicRule(questionId, rule.id),
                tooltip: 'Delete Rule',
              )
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text('Answer ', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<LogicCondition>(
                  value: rule.condition,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                  items: LogicCondition.values.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
                  onChanged: (val) {
                    if (val != null) controller.updateLogicRule(questionId, rule.copyWith(condition: val));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: rule.targetValue,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: 'Value'),
                  onChanged: (val) => controller.updateLogicRule(questionId, rule.copyWith(targetValue: val)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('THEN', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<LogicAction>(
                  value: rule.action,
                  decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                  items: LogicAction.values.map((a) => DropdownMenuItem(value: a, child: Text(a.name))).toList(),
                  onChanged: (val) {
                    if (val != null) controller.updateLogicRule(questionId, rule.copyWith(action: val));
                  },
                ),
              ),
              if (requiresTargetId && targetOptions.isNotEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: DropdownButtonFormField<String>(
                    value: validTargetId,
                    decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                    items: targetOptions,
                    onChanged: (val) {
                      if (val != null) controller.updateLogicRule(questionId, rule.copyWith(actionTargetId: val));
                    },
                  ),
                ),
              ],
              if (requiresTargetId && targetOptions.isEmpty) ...[
                const SizedBox(width: 8),
                const Expanded(
                  flex: 3,
                  child: Text('No valid targets available.', style: TextStyle(color: Colors.red, fontStyle: FontStyle.italic)),
                ),
              ],
              if (requiresScore) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    initialValue: rule.scoreValue?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(), hintText: 'Score to add'),
                    onChanged: (val) {
                      controller.updateLogicRule(questionId, rule.copyWith(scoreValue: int.tryParse(val)));
                    },
                  ),
                ),
              ]
            ],
          )
        ],
      ),
    );
  }
}
