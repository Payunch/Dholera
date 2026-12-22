import 'package:flutter/material.dart';
import 'apps/admin_app.dart';
import 'apps/app_bootstrap.dart';
import 'config/app_target.dart';

Future<void> main() async {
  await bootstrapApp(AppTarget.admin);
  runApp(const AdminApp());
}
