import 'package:flutter/material.dart';
import 'package:form_builder_admin/models/form_models.dart';
import 'package:form_builder_admin/ui/builder/form_canvas.dart';
import 'package:form_builder_admin/ui/builder/properties_panel.dart';
import 'package:form_builder_admin/ui/builder/sidebar_tools.dart';
import 'package:get/get.dart';
import '../../controllers/form_builder_controller.dart';
import '../preview/standard_preview.dart';
import '../preview/typeform_preview.dart';

class FormBuilderPage extends StatelessWidget {
  const FormBuilderPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Initialize controller
    final FormBuilderController controller = Get.put(FormBuilderController());

    return Scaffold(
      backgroundColor: Colors.grey.shade200,
      appBar: AppBar(
        title: const Text('Advanced Form Builder'),
        actions: [
          Obx(() {
            final currentLang = controller.currentEditingLanguage.value;
            final supportedLangs = controller.form.value.supportedLanguages;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: currentLang,
                    dropdownColor: Colors.blue.shade800,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    icon: const Icon(Icons.language, color: Colors.white),
                    items: supportedLangs.map((lang) {
                      return DropdownMenuItem(value: lang, child: Text(' $lang '));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) controller.currentEditingLanguage.value = val;
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.settings, color: Colors.white70, size: 20),
                  tooltip: 'Manage Languages',
                  onPressed: () => _showManageLanguagesDialog(context, controller),
                ),
              ],
            );
          }),
          const SizedBox(width: 8),
          const VerticalDivider(color: Colors.white24, indent: 12, endIndent: 12),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {
              if (controller.form.value.isTypeformMode) {
                Get.to(() => const TypeformPreview());
              } else {
                Get.to(() => const StandardPreview());
              }
            },
            icon: const Icon(Icons.preview, color: Colors.white),
            label: const Text('Preview', style: TextStyle(color: Colors.white)),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {
               controller.togglePreviewMode(!controller.form.value.isTypeformMode);
            },
            icon: const Icon(Icons.swap_horiz, color: Colors.white),
            label: Obx(() => Text(
              controller.form.value.isTypeformMode ? 'Switch to Standard' : 'Switch to Typeform',
              style: const TextStyle(color: Colors.white)
            )),
          ),
          const SizedBox(width: 16),
          ElevatedButton.icon(
             onPressed: () => _showPublishDialog(context, controller),
             icon: const Icon(Icons.save),
             label: const Text('Publish'),
             style: ElevatedButton.styleFrom(
               backgroundColor: Colors.green,
               foregroundColor: Colors.white
             )
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: Row(
        children: [
          // Left Sidebar
          const SidebarTools(),
          
          // Center Canvas
          const Expanded(
            child: FormCanvas(),
          ),
          
          // Right Properties Panel
          const PropertiesPanel(),
        ],
      ),
    );
  }

  void _showManageLanguagesDialog(BuildContext context, FormBuilderController controller) {
    final TextEditingController langController = TextEditingController();
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Manage Form Languages'),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Available languages:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Obx(() {
                  final form = controller.form.value;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: form.supportedLanguages.map((lang) {
                      return Chip(
                        label: Text(lang),
                        onDeleted: lang == form.defaultLanguage 
                            ? null // Cannot delete default language
                            : () => controller.removeSupportedLanguage(lang),
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: langController,
                        decoration: const InputDecoration(
                          hintText: 'e.g., es, fr, de',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: () {
                        if (langController.text.trim().isNotEmpty) {
                          controller.addSupportedLanguage(langController.text.trim().toLowerCase());
                          langController.clear();
                        }
                      },
                      child: const Text('Add'),
                    )
                  ],
                )
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            )
          ],
        );
      }
    );
  }

  void _showPublishDialog(BuildContext context, FormBuilderController controller) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Publish to Database'),
          content: SizedBox(
            width: 400,
            child: Obx(() {
              final config = controller.form.value.dataStoreConfig;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Select where your form entries will be saved when submitted:', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<DataStoreType>(
                    value: config.type,
                    decoration: const InputDecoration(labelText: 'Database Target', border: OutlineInputBorder()),
                    items: DataStoreType.values.map((type) => DropdownMenuItem(
                      value: type, 
                      child: Text(type.toString().split('.').last.toUpperCase())
                    )).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        controller.form.value = controller.form.value.copyWith(
                          dataStoreConfig: config.copyWith(type: val)
                        );
                      }
                    },
                  ),
                  if (config.type == DataStoreType.supabase || config.type == DataStoreType.googleSheets) ...[
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: config.endpointUrl ?? '',
                      decoration: const InputDecoration(labelText: 'Webhook / Endpoint URL', border: OutlineInputBorder()),
                      onChanged: (val) {
                         controller.form.value = controller.form.value.copyWith(
                           dataStoreConfig: config.copyWith(endpointUrl: val)
                         );
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: config.apiKey ?? '',
                      obscureText: true,
                      decoration: const InputDecoration(labelText: 'API/Bearer Key (Optional)', border: OutlineInputBorder()),
                      onChanged: (val) {
                         controller.form.value = controller.form.value.copyWith(
                           dataStoreConfig: config.copyWith(apiKey: val)
                         );
                      },
                    ),
                  ],
                  if (config.type == DataStoreType.googleSheets || config.type == DataStoreType.firebase) ...[
                     const SizedBox(height: 16),
                     TextFormField(
                      initialValue: config.tableOrSheetName ?? '',
                      decoration: const InputDecoration(labelText: 'Table / Sheet Name', border: OutlineInputBorder()),
                      onChanged: (val) {
                         controller.form.value = controller.form.value.copyWith(
                           dataStoreConfig: config.copyWith(tableOrSheetName: val)
                         );
                      },
                    ),
                  ]
                ],
              );
            }),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context), 
              child: const Text('Close')
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                Get.snackbar('Published', 'Form is now actively pushing to ${controller.form.value.dataStoreConfig.type.toString().split('.').last}!', 
                  backgroundColor: Colors.green, colorText: Colors.white, snackPosition: SnackPosition.BOTTOM);
              },
              child: const Text('Save Configuration'),
            )
          ],
        );
      }
    );
  }
}

// Forward declarations to make the code above compile
 