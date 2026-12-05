import 'package:flutter/material.dart';

class HalalMateNotificationService {
  static final ValueNotifier<int> unreadNotifications = ValueNotifier<int>(0);
  static final ValueNotifier<int> unreadMessages = ValueNotifier<int>(0);

  static void notifyUser({
    required BuildContext context,
    required String title,
    required String message,
    bool isMessage = false,
    VoidCallback? onTap,
  }) {
    unreadNotifications.value += 1;
    if (isMessage) {
      unreadMessages.value += 1;
    }

    // Nuna sanarwa mai kyau a sama/kasa tare da aikin budewa
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(message),
          ],
        ),
        action: onTap != null
            ? SnackBarAction(label: 'Bude', onPressed: onTap)
            : null,
        duration: const Duration(seconds: 4),
      ),
    );
  }
}