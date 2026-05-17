import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class FormSubmission {
  final String id;
  final String formId;
  final String? formName;
  final String userId;
  final String companyId;
  final Map<String, dynamic> answers; // Map of questionId -> value
  final DateTime createdAt;
  bool synced;

  FormSubmission({
    required this.id,
    required this.formId,
    this.formName,
    required this.userId,
    required this.companyId,
    required this.answers,
    required this.createdAt,
    this.synced = false,
  });

  factory FormSubmission.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> answers;
    if (json.containsKey('answers') && json['answers'] is Map) {
      answers = Map<String, dynamic>.from(json['answers']);
    } else {
      // Handle flat JSON from external sources (e.g. direct Apps Script rows)
      answers = Map<String, dynamic>.from(json);
      // Remove known metadata keys
      const metaKeys = ['id', 'formId', 'userId', 'companyId', 'createdAt', 'synced', 'formName'];
      for (var key in metaKeys) {
        answers.remove(key);
      }
    }

    return FormSubmission(
      id: (json['id'] ?? '').toString(),
      formId: (json['formId'] ?? '').toString(),
      formName: json['formName']?.toString(),
      userId: (json['userId'] ?? '').toString(),
      companyId: (json['companyId'] ?? '').toString(),
      answers: answers,
      createdAt: _parseDate(json['createdAt']),
      synced: json['synced'] ?? true,
    );
  }

  static DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is Timestamp) return date.toDate();
    if (date is String) {
      try {
        return DateTime.parse(date);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    Map<String, dynamic> safeAnswers = {};
    for (var entry in answers.entries) {
      final v = entry.value;
      if (v == null) {
        safeAnswers[entry.key] = '';
      } else if (v is DateTime) {
        safeAnswers[entry.key] = v.toIso8601String();
      } else if (v is List) {
        safeAnswers[entry.key] = v.map((e) => e?.toString() ?? '').join(', ');
      } else if (v is Map) {
        safeAnswers[entry.key] = v.toString();
      } else {
        // int, double, bool, String — convert all to String for safe transport
        safeAnswers[entry.key] = v.toString();
      }
    }

    return {
      'id': id,
      'formId': formId,
      'formName': formName,
      'userId': userId,
      'companyId': companyId,
      'answers': safeAnswers,
      'createdAt': createdAt.toIso8601String(),
      'synced': synced,
    };
  }
}
