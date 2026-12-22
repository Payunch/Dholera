import 'package:flutter/material.dart';
import '../models/app_update.dart';

/// Target-specific route callbacks registered at startup by UserApp or AdminApp.
/// This guarantees shared pages never import role-specific screens directly.
class AppNavigation {
  static WidgetBuilder? authHomeBuilder;
  static WidgetBuilder? authenticatedHomeBuilder;
  static WidgetBuilder? adminBusinessSettingsBuilder;
  static Future<bool?> Function(
    BuildContext context, {
    AppUpdate? update,
    bool initialExclusive,
  })? blogEditorLauncher;
  static void Function(Map<String, dynamic> data)? notificationTapHandler;

  static void resetToAuth(BuildContext context) {
    final builder = authHomeBuilder;
    if (builder == null) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: builder),
      (_) => false,
    );
  }

  static void resetToAuthenticatedHome(BuildContext context) {
    final builder = authenticatedHomeBuilder;
    if (builder == null) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: builder),
      (_) => false,
    );
  }
}
