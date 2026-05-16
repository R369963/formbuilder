import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppSnackbar {
  static void show(String title, String message, {Color? backgroundColor, Color? colorText, dynamic snackPosition}) {
    if (Get.context != null) {
      final messenger = ScaffoldMessenger.maybeOf(Get.context!);
      if (messenger != null) {
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: colorText ?? Colors.white)),
                const SizedBox(height: 4),
                Text(message, style: TextStyle(color: colorText ?? Colors.white)),
              ],
            ),
            backgroundColor: backgroundColor ?? Colors.grey[800],
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            margin: const EdgeInsets.all(8),
          ),
        );
      }
    } else {
      debugPrint('Snackbar fallback: $title - $message');
    }
  }
}
