import 'dart:io';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

import '../config/app_target.dart';
import '../consent.dart';
import '../firebase_options.dart';
import '../services/notification_service.dart';

Future<void> bootstrapApp(AppTarget target) async {
  AppTargetConfig.current = target;
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  if (kIsWeb) {
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: HydratedStorageDirectory.web,
    );
  } else {
    final appDocs = await getApplicationDocumentsDirectory();
    final targetDir = Directory(
      '${appDocs.path}${Platform.pathSeparator}${AppTargetConfig.hydratedStorageSubdir}',
    );
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: HydratedStorageDirectory(targetDir.path),
    );
  }

  await Future.wait([
    _initFirebase(),
    if (target == AppTarget.user) _initAds(),
    ConsentManager.init(),
  ]);
}

Future<void> _initFirebase() async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    debugPrint('Firebase core init error: $e');
  }

  try {
    await FirebaseAppCheck.instance
        .activate(
          androidProvider:
              kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
          appleProvider: AppleProvider.deviceCheck,
        )
        .timeout(const Duration(seconds: 3), onTimeout: () => null);
  } catch (e) {
    debugPrint('FirebaseAppCheck error (ignored): $e');
  }

  try {
    await NotificationService().initialize();
  } catch (e) {
    debugPrint('NotificationService init error: $e');
  }
}

Future<void> _initAds() async {
  try {
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      await MobileAds.instance.initialize();
    }
  } catch (e) {
    debugPrint('Ads initialization error: $e');
  }
}
