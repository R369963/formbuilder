import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../models/form_models.dart';
import '../../models/user_models.dart';
import '../../services/super_admin_service.dart';
import '../auth/login_page.dart';
import '../widgets/language_selector.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class SuperAdminDashboard extends StatefulWidget {
  const SuperAdminDashboard({Key? key}) : super(key: key);

  @override
  State<SuperAdminDashboard> createState() => _SuperAdminDashboardState();
}

class _SuperAdminDashboardState extends State<SuperAdminDashboard> {
  int _selectedIndex = 0;
  final SuperAdminService _adminService = SuperAdminService();

  void _showInviteDialog() {
    final TextEditingController nameControl = TextEditingController();
    final TextEditingController emailControl = TextEditingController();
    final TextEditingController passControl = TextEditingController();
    final RxBool isLoading = false.obs;

    Get.dialog(
      AlertDialog(
        title: const Text('Create Company Admin'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameControl, decoration: const InputDecoration(labelText: 'Company Name')),
            const SizedBox(height: 8),
            TextField(controller: emailControl, decoration: const InputDecoration(labelText: 'Admin Email')),
            const SizedBox(height: 8),
            TextField(controller: passControl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          Obx(() => ElevatedButton(
            onPressed: isLoading.value ? null : () async {
              if (nameControl.text.isEmpty || emailControl.text.isEmpty || passControl.text.isEmpty) {
                AppSnackbar.show('Error', 'Please fill all fields');
                return;
              }
              isLoading.value = true;
              try {
                await _adminService.createCompanyAdmin(
                  companyName: nameControl.text.trim(),
                  email: emailControl.text.trim(),
                  password: passControl.text.trim(),
                );
                Get.back(); // close dialog
                AppSnackbar.show('Success', 'Company Admin created successfully');
              } catch (e) {
                AppSnackbar.show('Error', e.toString());
              } finally {
                isLoading.value = false;
              }
            },
            child: isLoading.value 
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) 
              : const Text('Create'),
          )),
        ],
      )
    );
  }

  @override
  Widget build(BuildContext context) {
    final AuthController authController = Get.find<AuthController>();

    // Master list of all available complex components that might be gated
    final List<QuestionType> advancedFeatures = [
      QuestionType.signature,
      QuestionType.matrix,
      QuestionType.barcode,
      QuestionType.photo,
      QuestionType.video,
      QuestionType.audio,
      QuestionType.location,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('super_admin_portal'.tr, style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.purple.shade900,
        elevation: 1,
        actions: [
          const LanguageSelector(),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              authController.logout();
              Get.offAll(() => const LoginPage());
            },
          )
        ],
      ),
      body: Row(
        children: [
          // Sidebar
          Container(
            width: 250,
            color: Colors.white,
            child: ListView(
              children: [
                const DrawerHeader(
                  decoration: BoxDecoration(color: Colors.purple),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(Icons.admin_panel_settings, color: Colors.white, size: 48),
                      SizedBox(height: 8),
                      Text('System Settings', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.star),
                  title: Text('premium_features'.tr),
                  selected: _selectedIndex == 0,
                  selectedColor: Colors.purple,
                  onTap: () {
                    setState(() { _selectedIndex = 0; });
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.domain),
                  title: Text('tenants'.tr),
                  selected: _selectedIndex == 1,
                  selectedColor: Colors.purple,
                  onTap: () {
                     setState(() { _selectedIndex = 1; });
                  },
                ),
              ],
            ),
          ),
          const VerticalDivider(width: 1),
          // Content Area
          Expanded(
            child: Container(
              color: Colors.grey.shade50,
              padding: const EdgeInsets.all(32),
              child: _selectedIndex == 0 
                ? _buildPremiumManager(advancedFeatures, authController)
                : _buildTenantManager(),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildPremiumManager(List<QuestionType> advancedFeatures, AuthController authController) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Manage Premium Components', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text('Select which form elements require a premium subscription to be used by Admins.', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 32),
        Expanded(
          child: ListView.builder(
            itemCount: advancedFeatures.length,
            itemBuilder: (context, index) {
              return Obx(() {
                final type = advancedFeatures[index];
                final isPremium = authController.premiumComponents.contains(type);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPremium ? Colors.amber.shade50 : Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        isPremium ? Icons.monetization_on : Icons.check_circle,
                        color: isPremium ? Colors.amber.shade700 : Colors.green.shade600,
                      ),
                    ),
                    title: Text(type.toString().split('.').last.capitalizeFirst!, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(isPremium ? 'This component is gated.' : 'Available to free admins.', style: TextStyle(color: Colors.grey.shade600)),
                    ),
                    trailing: Switch(
                      value: isPremium,
                      activeColor: Colors.amber.shade600,
                      onChanged: (val) {
                        authController.togglePremiumStatus(type);
                      },
                    ),
                  ),
                );
              });
            },
          ),
        )
      ],
    );
  }

  Widget _buildTenantManager() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Manage Company Tenants', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                SizedBox(height: 8),
                Text('Invite Company Admins to create isolate form workspaces.', style: TextStyle(color: Colors.grey)),
              ],
            ),
            ElevatedButton.icon(
              onPressed: _showInviteDialog, 
              icon: const Icon(Icons.add_business), 
              label: const Text('Invite Company'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
            )
          ],
        ),
        const SizedBox(height: 32),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: _adminService.getCompanyAdminsStream(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error loading tenants. Check connection.'));
              }
              
              final admins = snapshot.data;
              if (admins == null || admins.isEmpty) {
                return const Center(child: Text('No company admins found.', style: TextStyle(color: Colors.grey)));
              }

              return ListView.builder(
                itemCount: admins.length,
                itemBuilder: (context, index) {
                  final user = admins[index];
                  return _buildCompanyCard(
                    user.companyName ?? 'Unknown Company', 
                    user.email, 
                    user.companyId ?? 'N/A', 
                    0, // hardcoded active forms
                  );
                },
              );
            },
          ),
        )
      ],
    );
  }

  Widget _buildCompanyCard(String name, String adminEmail, String tenantId, int activeForms) {
     return Container(
       margin: const EdgeInsets.only(bottom: 16),
       decoration: BoxDecoration(
         color: Colors.white,
         borderRadius: BorderRadius.circular(16),
         boxShadow: [
           BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
         ],
       ),
       child: Padding(
         padding: const EdgeInsets.all(20),
         child: Row(
           children: [
             Container(
               padding: const EdgeInsets.all(12),
               decoration: BoxDecoration(color: Colors.purple.shade50, borderRadius: BorderRadius.circular(14)),
               child: Icon(Icons.domain, color: Colors.purple.shade700, size: 28),
             ),
             const SizedBox(width: 20),
             Expanded(
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                   const SizedBox(height: 4),
                   Text('Admin: $adminEmail | ID: $tenantId', style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
                 ],
               ),
             ),
             Container(
               padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
               decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
               child: Text('$activeForms Active Forms', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
             ),
             const SizedBox(width: 16),
             IconButton(icon: Icon(Icons.more_vert, color: Colors.grey.shade500), onPressed: () {})
           ],
         ),
       )
     );
  }
}
