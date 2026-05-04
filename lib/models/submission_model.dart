import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';

class FormSubmission {
  final String id;
  final String formId;
  final String userId;
  final String companyId;
  final Map<String, dynamic> answers; // Map of questionId -> value
  final DateTime createdAt;
  bool synced;

  FormSubmission({
    required this.id,
    required this.formId,
    required this.userId,
    required this.companyId,
    required this.answers,
    required this.createdAt,
    this.synced = false,
  });

  factory FormSubmission.fromJson(Map<String, dynamic> json) {
    return FormSubmission(
      id: json['id'],
      formId: json['formId'],
      userId: json['userId'],
      companyId: json['companyId'],
      answers: Map<String, dynamic>.from(json['answers'] ?? {}),
      createdAt: json['createdAt'] is Timestamp 
          ? (json['createdAt'] as Timestamp).toDate()
          : DateTime.parse(json['createdAt']),
      synced: json['synced'] ?? true, // Default true if from Firestore
    );
  }

  Map<String, dynamic> toJson() {
    Map<String, dynamic> safeAnswers = {};
    for (var entry in answers.entries) {
      safeAnswers[entry.key] = entry.value is DateTime 
          ? (entry.value as DateTime).toIso8601String() 
          : entry.value;
    }

    return {
      'id': id,
      'formId': formId,
      'userId': userId,
      'companyId': companyId,
      'answers': safeAnswers,
      'createdAt': createdAt.toIso8601String(),
      'synced': synced,
    };
  }
}
