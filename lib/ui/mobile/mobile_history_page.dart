import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../models/submission_model.dart';
import '../../services/offline_sync_service.dart';
import '../../models/form_models.dart';
import '../../controllers/dashboard_controller.dart';
import '../../controllers/submission_controller.dart';

import 'mobile_form_filler.dart';
import 'package:form_builder_admin/utils/app_snackbar.dart';

class MobileHistoryPage extends StatefulWidget {
  const MobileHistoryPage({Key? key}) : super(key: key);

  @override
  State<MobileHistoryPage> createState() => _MobileHistoryPageState();
}

class _MobileHistoryPageState extends State<MobileHistoryPage> {
  final OfflineSyncService _syncService = Get.find<OfflineSyncService>();
  final DashboardController _dashboardController = Get.find<DashboardController>();
  final SubmissionController _submissionController = Get.find<SubmissionController>();
  
  List<FormSubmission> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    setState(() {
      _history = _syncService.getSubmissionHistory();
    });
  }

  String _getFormTitle(String formId) {
    try {
      final FormModel form = _dashboardController.forms.firstWhere((f) => f.id == formId);
      return form.title;
    } catch (_) {
      return 'Unknown Form';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        title: const Text('Offline Data & Sync', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        elevation: 0.5,
        actions: [
          Obx(() {
            final int pendingCount = _submissionController.pendingSubmissions.length;
            if (pendingCount == 0) return const SizedBox.shrink();
            
            return Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '$pendingCount Pending',
                    style: TextStyle(color: Colors.orange.shade800, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ),
            );
          })
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _loadHistory();
        },
      child: _history.isEmpty
          ? SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Container(
                height: MediaQuery.of(context).size.height * 0.7,
                alignment: Alignment.center,
                child: const Text('No submission history found.', style: TextStyle(color: Colors.grey, fontSize: 16)),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _history.length,
              itemBuilder: (context, index) {
                final submission = _history[index];
                final formTitle = _getFormTitle(submission.formId);
                final dateStr = DateFormat('MMM dd, yyyy - hh:mm a').format(submission.createdAt);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: submission.synced ? Colors.green.shade50 : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        submission.synced ? Icons.cloud_done : Icons.cloud_upload,
                        color: submission.synced ? Colors.green.shade600 : Colors.orange.shade600,
                      ),
                    ),
                    title: Text(formTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(dateStr, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: submission.synced ? Colors.green.shade50 : Colors.orange.shade50,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              submission.synced ? 'Synced' : 'Pending Sync',
                              style: TextStyle(
                                color: submission.synced ? Colors.green.shade700 : Colors.orange.shade700,
                                fontWeight: FontWeight.w600,
                                fontSize: 10
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                    trailing: Icon(Icons.chevron_right, color: Colors.grey.shade400),
                    onTap: () {
                      _showSubmissionDetails(context, submission, formTitle, dateStr);
                    },
                  ),
                );
              },
            ),
      ),
      floatingActionButton: Obx(() {
        final bool hasPending = _submissionController.pendingSubmissions.isNotEmpty;
        if (!hasPending) return const SizedBox.shrink();
        
        return FloatingActionButton.extended(
          onPressed: () async {
            await _submissionController.syncNow();
            _loadHistory(); // Reload UI to show updated synced status
          },
          backgroundColor: Colors.orange.shade600,
          icon: const Icon(Icons.sync, color: Colors.white),
          label: const Text('Sync Now', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        );
      }),
    );
  }

  void _showSubmissionDetails(BuildContext context, FormSubmission submission, String title, String dateStr) {
    // Try to load question titles from FormModel
    Map<String, String> questionTitles = {};
    FormModel? targetForm;
    try {
      targetForm = _dashboardController.forms.firstWhere((f) => f.id == submission.formId);
      for (var section in targetForm.sections) {
        for (var question in section.questions) {
          questionTitles[question.id] = question.title;
        }
      }
    } catch (_) {}

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: submission.synced ? Colors.green.shade50 : Colors.orange.shade50,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    submission.synced ? Icons.cloud_done : Icons.cloud_upload,
                    color: submission.synced ? Colors.green.shade600 : Colors.orange.shade600,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(dateStr, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
            const Divider(height: 32),
            const Text('Answers', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                shrinkWrap: true,
                children: submission.answers.entries.map((e) {
                  final String questionTitle = questionTitles[e.key] ?? e.key;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(questionTitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 6),
                        Text('${e.value}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: const Text('Close', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Get.back(); // close bottom sheet
                        if (targetForm != null) {
                          Get.to(() => MobileFormFiller(form: targetForm!, submissionToEdit: submission))
                            ?.then((_) => _loadHistory());
                        } else {
                          AppSnackbar.show('Error', 'Form definition not found to edit.');
                        }
                      },
                      icon: const Icon(Icons.edit, size: 18),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue.shade600,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      label: const Text('Edit Response', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
      isScrollControlled: true,
      ignoreSafeArea: false,
    );
  }
}
