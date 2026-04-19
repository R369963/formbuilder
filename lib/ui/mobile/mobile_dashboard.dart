import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/submission_controller.dart';
import '../../services/offline_sync_service.dart';
import '../../models/form_models.dart';
import '../auth/login_page.dart';
import 'mobile_form_filler.dart';

class MobileDashboardPage extends StatefulWidget {
  const MobileDashboardPage({Key? key}) : super(key: key);

  @override
  State<MobileDashboardPage> createState() => _MobileDashboardPageState();
}

class _MobileDashboardPageState extends State<MobileDashboardPage> {
  final AuthController _authController = Get.find<AuthController>();
  final DashboardController _dashboardController = Get.find<DashboardController>();
  final SubmissionController _submissionController = Get.find<SubmissionController>();
  final OfflineSyncService _syncService = Get.find<OfflineSyncService>();
  
  List<FormModel> _localForms = [];

  @override
  void initState() {
    super.initState();
    // Load local first
    _localForms = _syncService.getCachedForms();

    // Listen to dashboard updates to cache them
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

    // Initial manual cache sync check
    if (_dashboardController.forms.isNotEmpty) {
      _syncService.cacheForms(_dashboardController.forms);
      _localForms = _dashboardController.forms;
    }
  }

  void _logout() {
    _authController.logout();
    Get.offAll(() => const LoginPage());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Forms'),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync),
            tooltip: 'Sync Now',
            onPressed: () {
              _submissionController.syncNow();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: _logout,
          ),
        ],
      ),
      body: Column(
        children: [
          Obx(() => _submissionController.isOnline.value
              ? const SizedBox.shrink()
              : Container(
                  width: double.infinity,
                  color: Colors.orange.shade100,
                  padding: const EdgeInsets.all(8),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off, color: Colors.orange, size: 16),
                      SizedBox(width: 8),
                      Text('Offline Mode. Submissions will auto-sync when online.',
                          style: TextStyle(color: Colors.orange, fontSize: 12)),
                    ],
                  ),
                )),
          Obx(() {
            final unsynced = _submissionController.pendingSubmissions.length;
            if (unsynced == 0) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              color: Colors.blue.shade50,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.cloud_upload, color: Colors.blue, size: 16),
                  const SizedBox(width: 8),
                  Text('$unsynced Pending Syncs', style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  TextButton(
                    onPressed: _submissionController.syncNow,
                    child: const Text('SYNC'),
                  )
                ],
              ),
            );
          }),
          Expanded(
            child: _localForms.isEmpty
                ? const Center(child: Text('No forms available.'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _localForms.length,
                    itemBuilder: (context, index) {
                      final form = _localForms[index];
                      return Card(
                        elevation: 2,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          title: Text(form.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(form.description),
                          leading: const CircleAvatar(child: Icon(Icons.list_alt)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                             Get.to(() => MobileFormFiller(form: form));
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
