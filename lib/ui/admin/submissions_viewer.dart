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
      appBar: AppBar(
        title: const Text('Submissions Viewer'),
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
            return const Center(child: Text('No submissions found.'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final submission = FormSubmission.fromJson(docs[index].data() as Map<String, dynamic>);
              
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  title: Text('Submission for Form ID: ${submission.formId}'),
                  subtitle: Text('Submitted by: ${submission.userId} • ${DateFormat('yyyy-MM-dd HH:mm').format(submission.createdAt)}'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Table(
                        border: TableBorder.all(color: Colors.grey.shade300),
                        columnWidths: const {
                          0: FlexColumnWidth(1),
                          1: FlexColumnWidth(2),
                        },
                        children: [
                           const TableRow(
                             decoration: BoxDecoration(color: Color(0xFFF5F5F5)),
                             children: [
                               Padding(padding: EdgeInsets.all(8.0), child: Text('Question ID', style: TextStyle(fontWeight: FontWeight.bold))),
                               Padding(padding: EdgeInsets.all(8.0), child: Text('Answer', style: TextStyle(fontWeight: FontWeight.bold))),
                             ]
                           ),
                           ...submission.answers.entries.map((e) => TableRow(
                             children: [
                               Padding(padding: const EdgeInsets.all(8.0), child: Text(e.key.toString(), style: const TextStyle(fontSize: 12))),
                               Padding(padding: const EdgeInsets.all(8.0), child: Text(e.value.toString(), style: const TextStyle(fontSize: 14))),
                             ]
                           )).toList(),
                        ],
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
