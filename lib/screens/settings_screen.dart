import 'package:flutter/material.dart';

import '../services/notification_service.dart';

class SettingsScreen
    extends StatelessWidget {
  const SettingsScreen({
    super.key,
  });

  Future<void> testNotification(
      BuildContext context,
      ) async {
    await NotificationService
        .showTestNotification();

    if (!context.mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(
      const SnackBar(
        content: Text(
          'Test notification sent 🔔',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: ListView(
        children: [
          const SizedBox(
            height: 10,
          ),

          ListTile(
            leading: const CircleAvatar(
              child: Icon(
                Icons.notifications,
              ),
            ),
            title: const Text(
              'Test Notifications',
            ),
            subtitle: const Text(
              'Check if medicine notifications work',
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios,
              size: 16,
            ),
            onTap: () =>
                testNotification(
                  context,
                ),
          ),

          const Divider(),

          const ListTile(
            leading: CircleAvatar(
              child: Icon(
                Icons.medication,
              ),
            ),
            title: Text(
              'MediReminder',
            ),
            subtitle: Text(
              'Medicine reminder application',
            ),
          ),

          const ListTile(
            leading: Icon(
              Icons.info_outline,
            ),
            title: Text(
              'Version',
            ),
            subtitle: Text(
              '1.0.0',
            ),
          ),
        ],
      ),
    );
  }
}