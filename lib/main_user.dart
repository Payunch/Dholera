import 'package:flutter/material.dart';
import 'apps/app_bootstrap.dart';
import 'apps/user_app.dart';
import 'config/app_target.dart';

Future<void> main() async {
  await bootstrapApp(AppTarget.user);
  runApp(const UserApp());
}
