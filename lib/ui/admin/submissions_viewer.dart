import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../controllers/auth_controller.dart';
import '../../models/submission_model.dart';
import 'package:intl/intl.dart';

class SubmissionsViewerPage extends StatefulWidget {
  const SubmissionsViewerPage({Key? key}) : super(key: key);

  @override
  State<SubmissionsViewerPage> createState() => _SubmissionsViewerPageState();
}

class _SubmissionsViewerPageState extends State<SubmissionsViewerPage> {
  final AuthController _authController = Get.find<AuthController>();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  Widget build(BuildContext context) {
    final companyId = _authController.currentUser.value?.companyId ?? '';

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Submissions Viewer', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.blue.shade900,
        elevation: 1,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('submissions')
            .where('companyId', isEqualTo: companyId)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text('No submissions found.', style: TextStyle(color: Colors.grey.shade600, fontSize: 16)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final submission = FormSubmission.fromJson(docs[index].data() as Map<String, dynamic>);
              
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  collapsedBackgroundColor: Colors.white,
                  backgroundColor: Colors.blue.shade50.withOpacity(0.3),
                  shape: const Border(), // Removes top/bottom border lines
                  collapsedShape: const Border(),
                  tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.description, color: Colors.blue.shade700),
                  ),
                  title: Text('Form ID: ${submission.formId}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text('By: ${submission.userId}\n${DateFormat('MMM dd, yyyy - hh:mm a').format(submission.createdAt)}', style: TextStyle(color: Colors.grey.shade600, fontSize: 13, height: 1.4)),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade200),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Table(
                          border: TableBorder(
                            horizontalInside: BorderSide(color: Colors.grey.shade200),
                            verticalInside: BorderSide(color: Colors.grey.shade200),
                          ),
                          columnWidths: const {
                            0: FlexColumnWidth(1),
                            1: FlexColumnWidth(2),
                          },
                          children: [
                             TableRow(
                               decoration: BoxDecoration(color: Colors.grey.shade50),
                               children: [
                                 Padding(padding: const EdgeInsets.all(12.0), child: Text('Question ID', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700))),
                                 Padding(padding: const EdgeInsets.all(12.0), child: Text('Answer', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade700))),
                               ]
                             ),
                             ...submission.answers.entries.map((e) => TableRow(
                               children: [
                                 Padding(padding: const EdgeInsets.all(12.0), child: Text(e.key.toString(), style: TextStyle(fontSize: 13, color: Colors.grey.shade600))),
                                 Padding(padding: const EdgeInsets.all(12.0), child: Text(e.value.toString(), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500))),
                               ]
                             )).toList(),
                          ],
                        ),
                      ),
                    )
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
