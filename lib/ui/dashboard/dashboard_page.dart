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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'my_forms'.tr,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 22,
            letterSpacing: -0.5,
            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        foregroundColor: Theme.of(context).appBarTheme.foregroundColor,
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () {
               Get.to(() => const SubmissionsViewerPage());
            },
            icon: Icon(Icons.table_chart_rounded, color: isDark ? const Color(0xFFCBD5E1) : Colors.indigo.shade600),
            label: Text('submissions'.tr, style: TextStyle(color: isDark ? const Color(0xFFE2E8F0) : Colors.indigo.shade800, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
          TextButton.icon(
            onPressed: () {
               _showInviteDialog(context);
            },
            icon: Icon(Icons.person_add_rounded, color: isDark ? const Color(0xFFCBD5E1) : Colors.indigo.shade600),
            label: Text('invite_users'.tr, style: TextStyle(color: isDark ? const Color(0xFFE2E8F0) : Colors.indigo.shade800, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 8),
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
            icon: const Icon(Icons.analytics_rounded, color: Colors.amber),
            label: Text('Analytics', style: TextStyle(color: isDark ? Colors.amber.shade400 : Colors.amber.shade800, fontWeight: FontWeight.w800)),
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155)),
            tooltip: 'storage_settings'.tr,
            onPressed: () {
              Get.to(() => const StorageSettingsPage());
            },
          ),
          IconButton(
            icon: Icon(Icons.palette_outlined, color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155)),
            tooltip: 'company_branding'.tr,
            onPressed: () {
              Get.to(() => const BrandingSettingsPage());
            },
          ),
          const LanguageSelector(),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
            color: isDark ? Colors.yellow.shade400 : Colors.indigo.shade600,
            onPressed: () {
              Get.changeThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
            },
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: Icon(Icons.logout_rounded, color: isDark ? Colors.red.shade300 : Colors.red.shade600),
            onPressed: () {
              Get.find<AuthController>().logout();
              Get.offAll(() => const LoginPage());
            },
          ),
          const SizedBox(width: 12)
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Get.to(() => const TemplateSelectionPage());
        },
        icon: const Icon(Icons.add_rounded),
        label: Text('create_form'.tr, style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.5)),
        backgroundColor: Colors.indigo.shade600,
        foregroundColor: Colors.white,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      body: Obx(() {
        if (controller.forms.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.assignment_outlined, size: 88, color: isDark ? const Color(0xFF334155) : Colors.grey.shade300),
                const SizedBox(height: 16),
                Text('no_forms'.tr, style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade500, fontSize: 18, fontWeight: FontWeight.w600)),
              ],
            ),
          );
        }

        return GridView.builder(
          padding: const EdgeInsets.all(32),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 380,
            crossAxisSpacing: 32,
            mainAxisSpacing: 32,
            childAspectRatio: 1.25,
          ),
          itemCount: controller.forms.length,
          itemBuilder: (context, index) {
            final form = controller.forms[index];
            final int questionCount = form.sections.fold(0, (sum, sec) => sum + sec.questions.length);

            return Container(
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: isDark ? const Color(0xFF334155) : Colors.grey.shade200,
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: isDark ? Colors.black.withOpacity(0.2) : Colors.indigo.shade900.withOpacity(0.03),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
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
                    borderRadius: BorderRadius.circular(24),
                    child: Padding(
                      padding: const EdgeInsets.all(28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF312E81) : const Color(0xFFEEF2FF),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  Icons.description_rounded,
                                  color: isDark ? Colors.indigoAccent : Colors.indigo.shade600,
                                  size: 26,
                                ),
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  'Enterprise App',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: isDark ? const Color(0xFF34D399) : const Color(0xFF065F46),
                                  ),
                                ),
                              )
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            form.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: isDark ? Colors.white : const Color(0xFF1E1B4B),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            form.description.isEmpty ? 'No description provided.' : form.description,
                            style: TextStyle(
                              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const Spacer(),
                          Divider(color: isDark ? const Color(0xFF334155) : Colors.grey.shade100, height: 24),
                          Row(
                            children: [
                              Icon(Icons.format_list_bulleted_rounded, size: 16, color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
                              const SizedBox(width: 6),
                              Text(
                                '$questionCount Questions',
                                style: TextStyle(
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              Icon(Icons.language_rounded, size: 16, color: isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8)),
                              const SizedBox(width: 6),
                              Text(
                                '${form.supportedLanguages.length} Langs',
                                style: TextStyle(
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          )
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert_rounded, color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B)),
                      onSelected: (val) {
                        if (val == 'delete') {
                          controller.deleteForm(form.id);
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_forever_rounded, color: Colors.red, size: 18),
                              SizedBox(width: 8),
                              Text('Delete Form', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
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

  void _showInviteDialog(BuildContext context) {
    final TextEditingController emailControl = TextEditingController();
    final TextEditingController passControl = TextEditingController();
    final RxBool isLoading = false.obs;
    final AuthController authController = Get.find<AuthController>();
    final AdminService adminService = AdminService();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (authController.currentUser.value == null) {
      AppSnackbar.show('Error', 'Not logged in');
      return;
    }

    final String companyId = authController.currentUser.value!.companyId ?? 'unknown_company';
    final String companyName = authController.currentUser.value!.companyName ?? 'Unknown Company';

    Get.dialog(
      AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Invite User',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            color: isDark ? Colors.white : const Color(0xFF1E1B4B),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Invite a new end-user to $companyName.',
              style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: emailControl,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'User Email',
                labelStyle: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passControl,
              obscureText: true,
              style: TextStyle(color: isDark ? Colors.white : Colors.black87),
              decoration: InputDecoration(
                labelText: 'Password',
                labelStyle: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancel',
              style: TextStyle(color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569), fontWeight: FontWeight.bold),
            ),
          ),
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
                Get.back();
                AppSnackbar.show('Success', 'User invited successfully to $companyName');
              } catch (e) {
                AppSnackbar.show('Error', 'Failed to invite user: ${e.toString()}');
              } finally {
                isLoading.value = false;
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo.shade600,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: isLoading.value 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) 
              : const Text('Invite', style: TextStyle(fontWeight: FontWeight.bold)),
          )),
        ],
      )
    );
  }
}
