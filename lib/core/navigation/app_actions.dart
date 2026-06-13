import 'package:flutter/material.dart';
import 'package:flunexia_app/features/notifications/screens/notifications_screen.dart';

void openNotifications(BuildContext context) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
  );
}
