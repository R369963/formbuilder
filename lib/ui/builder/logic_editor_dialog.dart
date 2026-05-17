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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                Text(
                  'Logic Rules Builder',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: isDark ? const Color(0xFF94A3B8) : Colors.grey),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Add rules to change the flow of your form or calculate scores based on answers.',
              style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : Colors.grey),
            ),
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

                if (question == null) {
                  return Center(
                    child: Text(
                      'Question not found',
                      style: TextStyle(color: isDark ? const Color(0xFF64748B) : Colors.grey),
                    ),
                  );
                }

                if (question.logicRules.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.alt_route_rounded, size: 56, color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text(
                          'No logic rules applied yet.',
                          style: TextStyle(
                            color: isDark ? const Color(0xFF64748B) : Colors.grey,
                            fontStyle: FontStyle.italic,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tap "Add Logic Rule" below to get started.',
                          style: TextStyle(color: isDark ? const Color(0xFF475569) : Colors.grey.shade400, fontSize: 13),
                        ),
                      ],
                    ),
                  );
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
                      isDark: isDark,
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
              label: const Text('Add Logic Rule', style: TextStyle(fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? Colors.indigo.shade700 : Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
  final bool isDark;

  const _LogicRuleCard({
    required this.rule,
    required this.questionId,
    required this.form,
    required this.controller,
    required this.isDark,
  });

  List<DropdownMenuItem<String>> _getTargetOptions() {
    List<DropdownMenuItem<String>> options = [];
    if (rule.action == LogicAction.jumpToSection) {
      for (int i = 0; i < form.sections.length; i++) {
        options.add(DropdownMenuItem(
          value: form.sections[i].id,
          child: Text('Section ${i + 1}: ${form.sections[i].title}'),
        ));
      }
    } else if (rule.action == LogicAction.jumpToQuestion ||
        rule.action == LogicAction.showQuestion ||
        rule.action == LogicAction.hideQuestion) {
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

    List<DropdownMenuItem<String>> targetOptions = _getTargetOptions();
    String? validTargetId = rule.actionTargetId;
    if (requiresTargetId && targetOptions.isNotEmpty) {
      if (!targetOptions.any((opt) => opt.value == validTargetId)) {
        validTargetId = targetOptions.first.value;
        Future.microtask(() =>
            controller.updateLogicRule(questionId, rule.copyWith(actionTargetId: validTargetId ?? '')));
      }
    } else {
      validTargetId = null;
    }

    final Color cardBg = isDark ? const Color(0xFF0F172A) : Colors.blue.shade50;
    final Color cardBorder = isDark ? Colors.indigoAccent.withOpacity(0.4) : Colors.blue.shade200;
    final Color labelColor = isDark ? Colors.white : Colors.black87;

    final InputDecoration dropdownDeco = InputDecoration(
      isDense: true,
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
      filled: isDark,
      fillColor: isDark ? const Color(0xFF1E293B) : null,
    );

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade100,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'IF',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: isDark ? Colors.indigoAccent : Colors.blue.shade800,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete, color: Colors.red),
                onPressed: () => controller.removeLogicRule(questionId, rule.id),
                tooltip: 'Delete Rule',
              )
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text('Answer ', style: TextStyle(fontSize: 16, color: labelColor)),
              const SizedBox(width: 8),
              Expanded(
                child: DropdownButtonFormField<LogicCondition>(
                  value: rule.condition,
                  decoration: dropdownDeco,
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  style: TextStyle(color: labelColor, fontSize: 14),
                  items: LogicCondition.values
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text(c.name, style: TextStyle(color: labelColor)),
                          ))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) controller.updateLogicRule(questionId, rule.copyWith(condition: val));
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextFormField(
                  initialValue: rule.targetValue,
                  style: TextStyle(color: labelColor),
                  decoration: dropdownDeco.copyWith(hintText: 'Value', hintStyle: TextStyle(color: isDark ? const Color(0xFF475569) : Colors.grey.shade400)),
                  onChanged: (val) =>
                      controller.updateLogicRule(questionId, rule.copyWith(targetValue: val)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1A2D1A) : Colors.green.shade50,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'THEN',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 14,
                color: isDark ? Colors.greenAccent : Colors.green.shade800,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<LogicAction>(
                  value: rule.action,
                  decoration: dropdownDeco,
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  style: TextStyle(color: labelColor, fontSize: 14),
                  items: LogicAction.values
                      .map((a) => DropdownMenuItem(
                            value: a,
                            child: Text(a.name, style: TextStyle(color: labelColor)),
                          ))
                      .toList(),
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
                    decoration: dropdownDeco,
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(color: labelColor, fontSize: 14),
                    items: targetOptions,
                    onChanged: (val) {
                      if (val != null) controller.updateLogicRule(questionId, rule.copyWith(actionTargetId: val));
                    },
                  ),
                ),
              ],
              if (requiresTargetId && targetOptions.isEmpty) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: Text(
                    'No valid targets available.',
                    style: TextStyle(
                      color: isDark ? Colors.redAccent : Colors.red,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
              if (requiresScore) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    initialValue: rule.scoreValue?.toString() ?? '',
                    keyboardType: TextInputType.number,
                    style: TextStyle(color: labelColor),
                    decoration: dropdownDeco.copyWith(hintText: 'Score to add', hintStyle: TextStyle(color: isDark ? const Color(0xFF475569) : Colors.grey.shade400)),
                    onChanged: (val) {
                      controller.updateLogicRule(
                          questionId, rule.copyWith(scoreValue: int.tryParse(val)));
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
