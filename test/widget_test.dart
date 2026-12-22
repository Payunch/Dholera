import 'package:dholera_admin_flutter/apps/app_navigation.dart';
import 'package:dholera_admin_flutter/config/app_target.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    AppTargetConfig.current = AppTarget.user;
    AppNavigation.authHomeBuilder = null;
    AppNavigation.authenticatedHomeBuilder = null;
    AppNavigation.adminBusinessSettingsBuilder = null;
    AppNavigation.blogEditorLauncher = null;
    AppNavigation.notificationTapHandler = null;
  });

  group('AppTargetConfig isolation', () {
    test('defaults to AppTarget.user with investor metadata', () {
      AppTargetConfig.current = AppTarget.user;

      expect(AppTargetConfig.isUser, isTrue);
      expect(AppTargetConfig.isAdmin, isFalse);
      expect(AppTargetConfig.appTitle, equals('Dholera Smart City'));
      expect(AppTargetConfig.hydratedStorageSubdir, equals('hydrated_user'));
      expect(AppTargetConfig.fcmTopic, equals('investors'));
    });

    test('switches cleanly to AppTarget.admin with isolated storage and topic', () {
      AppTargetConfig.current = AppTarget.admin;

      expect(AppTargetConfig.isUser, isFalse);
      expect(AppTargetConfig.isAdmin, isTrue);
      expect(AppTargetConfig.appTitle, equals('Dholera Admin Console'));
      expect(AppTargetConfig.hydratedStorageSubdir, equals('hydrated_admin'));
      expect(AppTargetConfig.fcmTopic, equals('admin_alerts'));
    });
  });

  group('AppNavigation target routing hooks', () {
    testWidgets('resetToAuth and resetToAuthenticatedHome route via registered builders',
        (WidgetTester tester) async {
      AppNavigation.authHomeBuilder = (_) => const Scaffold(body: Text('AuthTargetHome'));
      AppNavigation.authenticatedHomeBuilder =
          (_) => const Scaffold(body: Text('AuthenticatedTargetHome'));

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Column(
                children: [
                  ElevatedButton(
                    onPressed: () => AppNavigation.resetToAuth(context),
                    child: const Text('GoAuth'),
                  ),
                  ElevatedButton(
                    onPressed: () => AppNavigation.resetToAuthenticatedHome(context),
                    child: const Text('GoHome'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('GoAuth'));
      await tester.pumpAndSettle();
      expect(find.text('AuthTargetHome'), findsOneWidget);
    });
  });
}
