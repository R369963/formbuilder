import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../models/form_models.dart';
import '../../models/form_templates.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/form_builder_controller.dart';
import '../builder/form_builder_page.dart';

class TemplateSelectionPage extends StatelessWidget {
  const TemplateSelectionPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final templates = FormTemplates.allTemplates;
    final dashboardController = Get.find<DashboardController>();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
      appBar: AppBar(
        title: Text(
          'Choose a Template',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
          ),
        ),
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        foregroundColor: isDark ? Colors.white : Colors.black87,
        elevation: isDark ? 0 : 1,
        surfaceTintColor: Colors.transparent,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Start from scratch ──────────────────────────────────────
            Text(
              'Start from scratch',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                final newForm = dashboardController.createNewForm();
                _openBuilder(newForm);
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 200,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E293B) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.indigoAccent.withOpacity(0.5) : Colors.blue.shade200,
                    width: 2,
                  ),
                  boxShadow: isDark
                      ? null
                      : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2))],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_box_rounded,
                      size: 48,
                      color: isDark ? Colors.indigoAccent : Colors.blue.shade600,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Blank Form',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Build from the ground up',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? const Color(0xFF64748B) : Colors.grey.shade500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 36),

            // ── Enterprise Templates ────────────────────────────────────
            Row(
              children: [
                Text(
                  'Enterprise App Templates',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF064E3B) : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: isDark ? Colors.greenAccent.withOpacity(0.4) : Colors.green.shade200),
                  ),
                  child: Text(
                    '${templates.length} templates',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.greenAccent : Colors.green.shade700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'AppSheet-style multi-tab mobile applications with built-in data dashboards.',
              style: TextStyle(
                color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),

            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 350,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.25,
              ),
              itemCount: templates.length,
              itemBuilder: (context, index) {
                final template = templates[index];
                // Cycle through a set of accent colors for visual variety
                final List<List<Color>> accentPairs = [
                  [const Color(0xFF6366F1), const Color(0xFFEEF2FF)], // indigo
                  [const Color(0xFF10B981), const Color(0xFFD1FAE5)], // emerald
                  [const Color(0xFFF59E0B), const Color(0xFFFEF3C7)], // amber
                  [const Color(0xFFEF4444), const Color(0xFFFFEEEE)], // red
                  [const Color(0xFF8B5CF6), const Color(0xFFF5F3FF)], // violet
                  [const Color(0xFF06B6D4), const Color(0xFFCFFAFE)], // cyan
                  [const Color(0xFFEC4899), const Color(0xFFFDF2F8)], // pink
                  [const Color(0xFF84CC16), const Color(0xFFF0FDF4)], // lime
                  [const Color(0xFFF97316), const Color(0xFFFFF7ED)], // orange
                  [const Color(0xFF14B8A6), const Color(0xFFF0FDFA)], // teal
                ];
                final pair = accentPairs[index % accentPairs.length];
                final accentColor = pair[0];
                final lightBg = pair[1];

                return InkWell(
                  onTap: () {
                    final newForm = dashboardController.createFormFromTemplate(template);
                    _openBuilder(newForm);
                  },
                  borderRadius: BorderRadius.circular(16),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E293B) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark ? const Color(0xFF334155) : Colors.transparent,
                        width: 1,
                      ),
                      boxShadow: isDark
                          ? null
                          : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 3))],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? accentColor.withOpacity(0.15)
                                    : lightBg,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.widgets_rounded, color: accentColor, size: 22),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? accentColor.withOpacity(0.12)
                                    : lightBg,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isDark
                                      ? accentColor.withOpacity(0.3)
                                      : accentColor.withOpacity(0.2),
                                ),
                              ),
                              child: Text(
                                'AppSheet',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? accentColor.withOpacity(0.9) : accentColor,
                                ),
                              ),
                            )
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          template.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          template.description,
                          style: TextStyle(
                            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                            fontSize: 12,
                            height: 1.4,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const Spacer(),
                        Row(
                          children: [
                            Icon(Icons.arrow_forward_rounded, size: 14, color: isDark ? accentColor : accentColor),
                            const SizedBox(width: 4),
                            Text(
                              'Use this template',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: isDark ? accentColor : accentColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openBuilder(FormModel form) {
    if (!Get.isRegistered<FormBuilderController>()) {
      Get.put(FormBuilderController());
    }
    Get.find<FormBuilderController>().initForm(form);
    Get.off(() => const FormBuilderPage());
  }
}
