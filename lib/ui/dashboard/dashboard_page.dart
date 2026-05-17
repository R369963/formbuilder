import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/form_builder_controller.dart';
import '../../controllers/auth_controller.dart';
import '../builder/form_builder_page.dart';
import '../auth/login_page.dart';
import '../../services/admin_service.dart';
import '../admin/submissions_viewer.dart';
import '../admin/storage_settings_page.dart';
import '../admin/branding_settings_page.dart';
import '../widgets/language_selector.dart';
import 'template_selection_page.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';
import 'data_dashboard_page.dart';
import '../../controllers/data_dashboard_controller.dart';
import '../premium/upgrade_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final DashboardController controller = Get.find<DashboardController>();

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: Text('my_forms'.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        centerTitle: false,
        elevation: 1,
        actions: [
          TextButton.icon(
            onPressed: () {
               Get.to(() => const SubmissionsViewerPage());
            },
            icon: const Icon(Icons.table_chart),
            label: Text('submissions'.tr),
          ),
          TextButton.icon(
            onPressed: () {
               _showInviteDialog();
            },
            icon: const Icon(Icons.person_add),
            label: Text('invite_users'.tr),
          ),
          TextButton.icon(
            onPressed: () async {
               final dataController = Get.put(DataDashboardController());
               await dataController.checkAccess();
               if (dataController.canAccessAnalytics.value) {
                 Get.to(() => const DataDashboardPage());
               } else {
                 Get.to(() => const UpgradePage());
               }
            },
            icon: const Icon(Icons.analytics, color: Colors.amber),
            label: Text('Analytics', style: TextStyle(color: Colors.amber.shade700, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'storage_settings'.tr,
            onPressed: () {
              Get.to(() => const StorageSettingsPage());
            },
          ),
          IconButton(
            icon: const Icon(Icons.palette),
            tooltip: 'company_branding'.tr,
            onPressed: () {
              Get.to(() => const BrandingSettingsPage());
            },
          ),
          const LanguageSelector(),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Get.find<AuthController>().logout();
              Get.offAll(() => const LoginPage()); // defined in previous phase, needs import
            },
          ),
          const SizedBox(width: 8)
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const TemplateSelectionPage());
        },
        icon: const Icon(Icons.add),
        label: Text('create_form'.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blue.shade600,
        foregroundColor: Colors.white,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      body: Obx(() {
        if (controller.forms.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment, size: 80, color: Colors.grey.shade300),
                const SizedBox(height: 16),
                Text('no_forms'.tr, style: TextStyle(color: Colors.grey.shade500, fontSize: 18)),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(24),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 350,
            crossAxisSpacing: 24,
            mainAxisSpacing: 24,
            childAspectRatio: 1.2,
          ),
          itemCount: controller.forms.length,
          itemBuilder: (context, index) {
            final form = controller.forms[index];
            final int questionCount = form.sections.fold(0, (sum, sec) => sum + sec.questions.length);

            return Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  InkWell(
                    onTap: () {
                      if (!Get.isRegistered<FormBuilderController>()) {
                        Get.put(FormBuilderController());
                      }
                      Get.find<FormBuilderController>().initForm(form);
                      Get.to(() => const FormBuilderPage());
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(14)),
                                child: Icon(Icons.description, color: Colors.blue.shade700, size: 28),
                              ),
                              const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.green.shade50,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    'Enterprise App',
                                    style: TextStyle(
                                      fontSize: 11, 
                                      fontWeight: FontWeight.w700, 
                                      color: Colors.green.shade700 
                                    )
                                  ),
                                )
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(form.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 8),
                          Text(form.description.isEmpty ? 'No description provided.' : form.description, style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4), maxLines: 2, overflow: TextOverflow.ellipsis),
                          const Spacer(),
                          Divider(color: Colors.grey.shade200, height: 24),
                          Row(
                            children: [
                              Icon(Icons.format_list_bulleted, size: 16, color: Colors.grey.shade400),
                              const SizedBox(width: 6),
                              Text('$questionCount Questions', style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                              const Spacer(),
                              Icon(Icons.language, size: 16, color: Colors.grey.shade400),
                              const SizedBox(width: 6),
                              Text('${form.supportedLanguages.length} Langs', style: TextStyle(color: Colors.grey.shade600, fontSize: 13, fontWeight: FontWeight.w500)),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, color: Colors.grey),
                      onSelected: (val) {
                        if (val == 'delete') {
                          controller.deleteForm(form.id);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(value: 'delete', child: Text('Delete Form', style: TextStyle(color: Colors.red))),
                      ]
                    )
                  )
                ],
              ),
            );
          },
        );
      }),
    );
  }

  void _showInviteDialog() {
    final TextEditingController emailControl = TextEditingController();
    final TextEditingController passControl = TextEditingController();
    final RxBool isLoading = false.obs;
    final AuthController authController = Get.find<AuthController>();
    final AdminService adminService = AdminService();

    if (authController.currentUser.value == null) {
      AppSnackbar.show('Error', 'Not logged in');
      return;
    }

    final String companyId = authController.currentUser.value!.companyId ?? 'unknown_company';
    final String companyName = authController.currentUser.value!.companyName ?? 'Unknown Company';

    Get.dialog(
      AlertDialog(
        title: const Text('Invite User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Invite a new end-user to $companyName.', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            TextField(controller: emailControl, decoration: const InputDecoration(labelText: 'User Email')),
            const SizedBox(height: 8),
            TextField(controller: passControl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          Obx(() => ElevatedButton(
            onPressed: isLoading.value ? null : () async {
              if (emailControl.text.isEmpty || passControl.text.isEmpty) {
                AppSnackbar.show('Error', 'Please fill all fields');
                return;
              }
              isLoading.value = true;
              try {
                await adminService.inviteCompanyUser(
                  email: emailControl.text.trim(),
                  password: passControl.text.trim(),
                  companyId: companyId,
                  companyName: companyName,
                );
                Get.back(); // close dialog
                AppSnackbar.show('Success', 'User invited successfully to $companyName');
              } catch (e) {
                AppSnackbar.show('Error', 'Failed to invite user: ${e.toString()}');
              } finally {
                isLoading.value = false;
              }
            },
            child: isLoading.value 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) 
              : const Text('Invite'),
          )),
        ],
      )
    );
  }
}
