import 'package:dholera_admin_flutter/apps/admin_app.dart';
import 'package:dholera_admin_flutter/apps/app_navigation.dart';
import 'package:dholera_admin_flutter/apps/user_app.dart';
import 'package:dholera_admin_flutter/config/app_target.dart';
import 'package:dholera_admin_flutter/firebase_options.dart';
import 'package:dholera_admin_flutter/pages/admin/admin_bottom_nav_bar.dart';
import 'package:dholera_admin_flutter/pages/admin/admin_login_page.dart';
import 'package:dholera_admin_flutter/pages/leads_page.dart';
import 'package:dholera_admin_flutter/pages/user/investor_onboarding_setup_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_auth_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_bottom_nav_bar.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryHydratedStorage implements Storage {
  final Map<String, dynamic> _store = <String, dynamic>{};

  @override
  dynamic read(String key) => _store[key];

  @override
  Future<void> write(String key, dynamic value) async {
    _store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _store.remove(key);
  }

  @override
  Future<void> clear() async {
    _store.clear();
  }

  @override
  Future<void> close() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    HydratedBloc.storage = _InMemoryHydratedStorage();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    setupFirebaseCoreMocks();
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {
      // MockFirebaseApp.initializeCore() already registers [DEFAULT].
    }

    const secureStorageChannel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (MethodCall call) async {
      if (call.method == 'readAll') return <String, String>{};
      return null;
    });

    const connectivityChannel = MethodChannel(
      'dev.fluttercommunity.plus/connectivity',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivityChannel, (MethodCall call) async {
      if (call.method == 'check') return <String>['wifi'];
      return null;
    });

    const connectivityStreamChannel = MethodChannel(
      'dev.fluttercommunity.plus/connectivity_status',
    );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(connectivityStreamChannel,
            (MethodCall call) async {
      return null;
    });
  });

  tearDown(() {
    AppTargetConfig.current = AppTarget.user;
    AppNavigation.authHomeBuilder = null;
    AppNavigation.authenticatedHomeBuilder = null;
    AppNavigation.adminBusinessSettingsBuilder = null;
    AppNavigation.blogEditorLauncher = null;
    AppNavigation.notificationTapHandler = null;
  });

  testWidgets(
      'UserApp renders UserAuthPage without any Admin toggle/pill or admin controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UserApp(homeOverride: UserAuthPage()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(AppTargetConfig.isUser, isTrue);
    expect(AppTargetConfig.isAdmin, isFalse);
    expect(AppNavigation.adminBusinessSettingsBuilder, isNull);
    expect(AppNavigation.blogEditorLauncher, isNull);

    expect(find.byType(UserAuthPage), findsOneWidget);
    expect(find.text('SIGN UP'), findsOneWidget);
    expect(find.text('SIGN IN'), findsOneWidget);
    expect(find.text('CONTINUE'), findsOneWidget);

    // Ensure no Admin login pill, switcher, or admin screens appear in UserApp
    expect(find.text('ADMIN'), findsNothing);
    expect(find.text('Administrator sign in'), findsNothing);
    expect(find.text('EXECUTIVE OPERATIONS CONSOLE'), findsNothing);
    expect(find.byType(AdminLoginPage), findsNothing);
    expect(find.byType(AdminBottomNavBar), findsNothing);
    expect(find.byType(LeadsPage), findsNothing);
  });

  testWidgets(
      'UserApp renders 4-tab UserBottomNavBar without AdminBottomNavBar or LeadsPage',
      (WidgetTester tester) async {
    await tester.pumpWidget(const UserApp(homeOverride: UserBottomNavBar()));
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.byType(UserBottomNavBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(4));
    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Intelligence'), findsOneWidget);
    expect(find.text('Maps & Vault'), findsOneWidget);
    expect(find.text('Investor Desk'), findsOneWidget);

    expect(find.byType(AdminBottomNavBar), findsNothing);
    expect(find.byType(LeadsPage), findsNothing);
    expect(find.text('ADMIN CONSOLE'), findsNothing);
    expect(find.text('INVESTOR VIEW'), findsNothing);
  });

  testWidgets('UserApp renders InvestorOnboardingSetupPage cleanly',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const UserApp(homeOverride: InvestorOnboardingSetupPage()),
    );
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.byType(InvestorOnboardingSetupPage), findsOneWidget);
    expect(find.text('PERSONALIZE YOUR DESK'), findsOneWidget);
    expect(find.text('PRIMARY INVESTMENT GOAL'), findsOneWidget);
    expect(find.text('TARGET BUDGET TIER'), findsOneWidget);
    expect(find.text('PREFERRED TP ZONE'), findsOneWidget);
    expect(find.text('INVESTMENT HORIZON'), findsOneWidget);
    expect(find.text('COMPLETE SETUP & ENTER'), findsOneWidget);
    expect(find.text('SKIP'), findsOneWidget);
  });

  testWidgets(
      'AdminApp renders AdminLoginPage operations console isolated from investor signup',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AdminApp(homeOverride: AdminLoginPage()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(AppTargetConfig.isAdmin, isTrue);
    expect(AppTargetConfig.isUser, isFalse);
    expect(AppNavigation.adminBusinessSettingsBuilder, isNotNull);
    expect(AppNavigation.blogEditorLauncher, isNotNull);

    expect(find.byType(AdminLoginPage), findsOneWidget);
    expect(find.text('EXECUTIVE OPERATIONS CONSOLE'), findsOneWidget);
    expect(find.text('Dholera Admin Sign In'), findsOneWidget);
    expect(find.text('ADMIN USERNAME'), findsOneWidget);
    expect(find.text('PASSWORD'), findsOneWidget);
    expect(find.text('ACCESS OPERATIONS CONSOLE'), findsOneWidget);

    // Ensure investor signup UI is absent from AdminApp
    expect(find.byType(UserAuthPage), findsNothing);
    expect(find.byType(UserBottomNavBar), findsNothing);
    expect(find.text('SIGN UP'), findsNothing);
    expect(find.text('New here? Create an investor account'), findsNothing);
  });
}
