import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/submission_controller.dart';
import '../../controllers/branding_controller.dart';
import '../../services/offline_sync_service.dart';
import '../../models/form_models.dart';
import '../auth/login_page.dart';
import 'mobile_form_filler.dart';
import '../widgets/language_selector.dart';
import '../premium/upgrade_page.dart';
import '../dashboard/data_dashboard_page.dart';
import '../../controllers/data_dashboard_controller.dart';

class MobileDashboardPage extends StatefulWidget {
  const MobileDashboardPage({Key? key}) : super(key: key);

  @override
  State<MobileDashboardPage> createState() => _MobileDashboardPageState();
}

class _MobileDashboardPageState extends State<MobileDashboardPage> {
  final AuthController _authController = Get.find<AuthController>();
  final DashboardController _dashboardController = Get.find<DashboardController>();
  final SubmissionController _submissionController = Get.find<SubmissionController>();
  final BrandingController _brandingController = Get.find<BrandingController>();
  final OfflineSyncService _syncService = Get.find<OfflineSyncService>();

  List<FormModel> _localForms = [];
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _localForms = _syncService.getCachedForms();

    ever(_dashboardController.formsRx, (List<FormModel> forms) {
      if (forms.isNotEmpty) {
        _syncService.cacheForms(forms);
        if (mounted) {
          setState(() {
            _localForms = forms;
          });
        }
      }
    });

    if (_dashboardController.forms.isNotEmpty) {
      _syncService.cacheForms(_dashboardController.forms);
      _localForms = _dashboardController.forms;
    }
  }

  void _logout() {
    _authController.logout();
    Get.offAll(() => const LoginPage());
  }

  Future<void> _handleSync() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    Get.dialog(
      Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : Colors.white,
              borderRadius: const BorderRadius.all(Radius.circular(16)),
              border: isDark ? Border.all(color: const Color(0xFF334155)) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(width: 16),
                Text(
                  'syncing'.tr,
                  style: TextStyle(
                    fontSize: 16,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      barrierDismissible: false,
    );
    await _submissionController.syncNow();
    Get.back();
  }

  Widget _buildFormsList(bool isDark) {
    return Column(
      children: [
        // Offline banner
        Obx(() => _submissionController.isOnline.value
            ? const SizedBox.shrink()
            : Container(
                margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2D1900) : Colors.orange.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? Colors.orange.shade800 : Colors.orange.shade200,
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.wifi_off, color: Colors.orange.shade400, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'offline_mode'.tr,
                        style: TextStyle(
                          color: isDark ? Colors.orange.shade300 : Colors.orange.shade800,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              )),

        // Pending sync banner
        Obx(() {
          final unsynced = _submissionController.pendingSubmissions.length;
          if (unsynced == 0) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            width: double.infinity,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0C1A2E) : Colors.blue.shade50,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isDark ? const Color(0xFF1E3A5F) : Colors.blue.shade200,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.cloud_upload, color: isDark ? Colors.indigoAccent : Colors.blue.shade700, size: 20),
                const SizedBox(width: 12),
                Text(
                  '$unsynced ${'pending_syncs'.tr}',
                  style: TextStyle(
                    color: isDark ? const Color(0xFF93C5FD) : Colors.blue.shade800,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _handleSync,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _brandingController.themeColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  child: Text('sync_now'.tr),
                )
              ],
            ),
          );
        }),

        // Forms list
        Expanded(
          child: _localForms.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.assignment_outlined,
                          size: 72,
                          color: isDark ? const Color(0xFF334155) : Colors.grey.shade300,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'no_forms'.tr,
                          style: TextStyle(
                            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Forms assigned to you will appear here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? const Color(0xFF475569) : Colors.grey.shade400,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _localForms.length,
                  itemBuilder: (context, index) {
                    final form = _localForms[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: isDark
                            ? Border.all(color: const Color(0xFF334155))
                            : null,
                        boxShadow: isDark
                            ? null
                            : [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                        title: Text(
                          form.title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        subtitle: form.description.isNotEmpty
                            ? Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Text(
                                  form.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                ),
                              )
                            : null,
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isDark
                                ? _brandingController.themeColor.withOpacity(0.15)
                                : _brandingController.themeColorLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.description_rounded,
                            color: _brandingController.themeColor,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: isDark ? const Color(0xFF64748B) : Colors.grey.shade400,
                        ),
                        onTap: () {
                          Get.to(() => MobileFormFiller(form: form));
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final branding = _brandingController.currentBranding.value;
      final themeColor = _brandingController.themeColor;

      String title = _currentIndex == 0 ? 'my_forms'.tr : 'analytics'.tr;
      if (_currentIndex == 0 &&
          branding?.companyName != null &&
          branding!.companyName!.isNotEmpty) {
        title = branding.companyName!;
      }

      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.grey.shade50,
        appBar: AppBar(
          title: Row(
            children: [
              if (branding?.logoUrl != null && branding!.logoUrl!.isNotEmpty) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    branding.logoUrl!,
                    height: 32,
                    width: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        Icon(Icons.business, color: themeColor),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : themeColor,
                ),
              ),
            ],
          ),
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          foregroundColor: isDark ? Colors.white : themeColor,
          elevation: isDark ? 0 : 1,
          surfaceTintColor: Colors.transparent,
          actions: [
            // Dark mode toggle
            IconButton(
              icon: Icon(
                isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                color: isDark ? Colors.yellow.shade400 : themeColor,
              ),
              onPressed: () {
                Get.changeThemeMode(isDark ? ThemeMode.light : ThemeMode.dark);
              },
            ),
            const LanguageSelector(),
            IconButton(
              icon: const Icon(Icons.sync_rounded),
              tooltip: 'sync_now'.tr,
              onPressed: _handleSync,
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              onPressed: _logout,
            ),
          ],
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildFormsList(isDark),
            Obx(() {
              final user = _authController.currentUser.value;
              if (user == null) return const SizedBox.shrink();

              final dataController = Get.put(DataDashboardController());
              return Obx(() {
                if (dataController.isLoading.value &&
                    dataController.canAccessAnalytics.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (dataController.canAccessAnalytics.value) {
                  return const DataDashboardPage();
                } else {
                  return const UpgradePage();
                }
              });
            }),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: _currentIndex,
          selectedItemColor: themeColor,
          unselectedItemColor: isDark ? const Color(0xFF64748B) : Colors.grey,
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          elevation: isDark ? 0 : 8,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: [
            BottomNavigationBarItem(
              icon: const Icon(Icons.list_alt_rounded),
              label: 'my_forms'.tr,
            ),
            BottomNavigationBarItem(
              icon: const Icon(Icons.analytics_rounded),
              label: 'analytics'.tr,
            ),
          ],
        ),
      );
    });
  }
}
