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

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Choose a Template', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Start from scratch',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            InkWell(
              onTap: () {
                final newForm = dashboardController.createNewForm();
                _openBuilder(newForm);
              },
              child: Container(
                width: 200,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.blue.shade200, width: 2),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_box, size: 48, color: Colors.blue.shade600),
                    const SizedBox(height: 16),
                    const Text('Blank Form', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Enterprise App Templates',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'AppSheet-style multi-tab mobile applications with built-in data dashboards.',
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 350,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1.3,
              ),
              itemCount: templates.length,
              itemBuilder: (context, index) {
                final template = templates[index];
                return InkWell(
                  onTap: () {
                    final newForm = dashboardController.createFormFromTemplate(template);
                    _openBuilder(newForm);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2)),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.green.shade50,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(Icons.widgets, color: Colors.green.shade700),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.green.shade100,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text('AppSheet', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)),
                            )
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(template.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 8),
                        Text(template.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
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
    Get.off(() => const FormBuilderPage()); // off so going back from builder goes to dashboard
  }
}
