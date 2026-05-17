import 'package:flutter/material.dart';
import 'package:form_builder_admin/models/form_models.dart';
import 'package:form_builder_admin/ui/builder/form_canvas.dart';
import 'package:form_builder_admin/ui/builder/properties_panel.dart';
import 'package:form_builder_admin/ui/builder/sidebar_tools.dart';
import 'package:get/get.dart';
import '../../controllers/form_builder_controller.dart';
import '../preview/standard_preview.dart';
import '../preview/typeform_preview.dart';
import '../preview/appsheet_preview.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class FormBuilderPage extends StatelessWidget {
  const FormBuilderPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final FormBuilderController controller = Get.put(FormBuilderController());
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade100,
      appBar: AppBar(
        title: Text(
          'Advanced Form Builder',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: -0.5,
            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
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
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w800),
                    icon: Icon(Icons.language_rounded, color: isDark ? Colors.indigoAccent : Colors.indigo.shade600),
                    items: supportedLangs.map((lang) {
                      return DropdownMenuItem(
                        value: lang,
                        child: Text(' $lang ', style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) controller.currentEditingLanguage.value = val;
                    },
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.settings_outlined, color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, size: 20),
                  tooltip: 'Manage Languages',
                  onPressed: () => _showManageLanguagesDialog(context, controller),
                ),
              ],
            );
          }),
          const SizedBox(width: 8),
          VerticalDivider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade200, indent: 14, endIndent: 14),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {
              Get.to(() => const AppSheetPreview());
            },
            icon: Icon(Icons.preview_rounded, color: isDark ? Colors.indigoAccent : Colors.indigo.shade600),
            label: Text('Preview', style: TextStyle(color: isDark ? Colors.indigoAccent : Colors.indigo.shade700, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          ElevatedButton.icon(
             onPressed: () => _showPublishDialog(context, controller),
             icon: const Icon(Icons.cloud_upload_rounded),
             label: const Text('Publish', style: TextStyle(fontWeight: FontWeight.w800)),
             style: ElevatedButton.styleFrom(
               backgroundColor: Colors.green.shade600,
               foregroundColor: Colors.white,
               elevation: 0,
               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
               padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Manage Form Languages',
            style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B)),
          ),
          content: SizedBox(
            width: 350,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Available languages:',
                  style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.grey.shade300 : Colors.black87),
                ),
                const SizedBox(height: 12),
                Obx(() {
                  final form = controller.form.value;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: form.supportedLanguages.map((lang) {
                      return Chip(
                        backgroundColor: isDark ? const Color(0xFF334155) : Colors.grey.shade100,
                        label: Text(lang, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
                        onDeleted: lang == form.defaultLanguage 
                            ? null
                            : () => controller.removeSupportedLanguage(lang),
                      );
                    }).toList(),
                  );
                }),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: langController,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          hintText: 'e.g., es, fr, de',
                          hintStyle: TextStyle(color: isDark ? Colors.grey.shade500 : Colors.grey.shade400),
                          isDense: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                        backgroundColor: Colors.indigo.shade600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: () {
                        if (langController.text.trim().isNotEmpty) {
                          controller.addSupportedLanguage(langController.text.trim().toLowerCase());
                          langController.clear();
                        }
                      },
                      child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                    )
                  ],
                )
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Done', style: TextStyle(color: isDark ? Colors.grey.shade300 : Colors.indigo, fontWeight: FontWeight.w800)),
            )
          ],
        );
      }
    );
  }

  void _showPublishDialog(BuildContext context, FormBuilderController controller) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          title: Text(
            'Publish to Database',
            style: TextStyle(fontWeight: FontWeight.w800, color: isDark ? Colors.white : const Color(0xFF1E1B4B)),
          ),
          content: SizedBox(
            width: 420,
            child: Obx(() {
              final config = controller.form.value.dataStoreConfig;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select where your form entries will be saved when submitted:',
                    style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 20),
                  DropdownButtonFormField<DataStoreType>(
                    value: config.type,
                    dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      labelText: 'Database Target',
                      labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    items: DataStoreType.values.map((type) => DropdownMenuItem(
                      value: type, 
                      child: Text(type.toString().split('.').last.toUpperCase(), style: TextStyle(color: isDark ? Colors.white : Colors.black87))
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
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Webhook / Endpoint URL',
                        labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'API/Bearer Key (Optional)',
                        labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        labelText: 'Table / Sheet Name',
                        labelStyle: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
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
              child: Text(
                'Close',
                style: TextStyle(color: isDark ? Colors.grey.shade400 : Colors.grey.shade600, fontWeight: FontWeight.bold),
              )
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                AppSnackbar.show(
                  'Published',
                  'Form is now actively pushing to ${controller.form.value.dataStoreConfig.type.toString().split('.').last}!', 
                  backgroundColor: Colors.green.shade600,
                  colorText: Colors.white,
                  snackPosition: SnackPosition.BOTTOM,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              ),
              child: const Text('Save Configuration', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          ],
        );
      }
    );
  }
}