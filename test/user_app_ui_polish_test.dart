import 'package:dholera_admin_flutter/apps/app_navigation.dart';
import 'package:dholera_admin_flutter/apps/user_app.dart';
import 'package:dholera_admin_flutter/blocs/localization/localization_state.dart';
import 'package:dholera_admin_flutter/blocs/theme/theme_state.dart';
import 'package:dholera_admin_flutter/config/app_target.dart';
import 'package:dholera_admin_flutter/firebase_options.dart';
import 'package:dholera_admin_flutter/models/project.dart';
import 'package:dholera_admin_flutter/pages/about_page.dart';
import 'package:dholera_admin_flutter/pages/clearance_engine_page.dart';
import 'package:dholera_admin_flutter/pages/investor_landing_page.dart';
import 'package:dholera_admin_flutter/pages/investor_profile_page.dart';
import 'package:dholera_admin_flutter/pages/maps_vault_hub_page.dart';
import 'package:dholera_admin_flutter/pages/project_detail_page.dart';
import 'package:dholera_admin_flutter/pages/settings_page.dart';
import 'package:dholera_admin_flutter/pages/tp_maps_page.dart';
import 'package:dholera_admin_flutter/pages/updates_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_auth_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_bottom_nav_bar.dart';
import 'package:dholera_admin_flutter/pages/user/user_splash_page.dart';
import 'package:dholera_admin_flutter/pages/vault_page.dart';
import 'package:dholera_admin_flutter/theme/board_theme.dart';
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

  void configureNarrowViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpScaledInTheme(
    WidgetTester tester, {
    required Widget child,
    required bool dark,
    Duration settleDuration = const Duration(milliseconds: 250),
  }) async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'theme_mode': dark ? 'dark' : 'light',
    });
    await tester.pumpWidget(
      UserApp(
        homeOverride: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.25),
          ),
          child: child,
        ),
      ),
    );
    await tester.pump(settleDuration);
    expect(tester.takeException(), isNull);
  }

  Future<void> unmountAndFlush(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  }

  group('Theme & Localization State Contracts', () {
    test('LocalizationState defaults to Locale("en")', () {
      const state = LocalizationState();
      expect(state.locale, const Locale('en'));
      expect(state.translate('missing_key'), 'missing_key');
    });

    test('ThemeState maps light & dark tokens and preserves AppBoardTheme enum indices', () {
      expect(AppBoardTheme.blueBoard.index, 0);
      expect(AppBoardTheme.beigeBoard.index, 1);
      expect(AppBoardTheme.standard.index, 2);

      const lightStandard = ThemeState(boardTheme: AppBoardTheme.standard);
      const lightBeige = ThemeState(boardTheme: AppBoardTheme.beigeBoard);
      const darkState = ThemeState(boardTheme: AppBoardTheme.blueBoard);

      expect(lightStandard.colors.background, const Color(0xFFF8FAFC));
      expect(lightStandard.colors.primary, const Color(0xFFFF7A00));
      expect(lightBeige.colors.background, const Color(0xFFF8FAFC));
      expect(lightBeige.colors.primary, const Color(0xFFFF7A00));

      expect(darkState.colors.background, const Color(0xFF020617));
      expect(darkState.colors.primary, const Color(0xFFFF7A00));

      expect(ThemeState.fromJson(const {'boardTheme': 0}).boardTheme,
          AppBoardTheme.blueBoard);
      expect(ThemeState.fromJson(const {'boardTheme': 1}).boardTheme,
          AppBoardTheme.beigeBoard);
      expect(ThemeState.fromJson(const {'boardTheme': 2}).boardTheme,
          AppBoardTheme.standard);
    });
  });

  group('M1 User App Narrow Viewport & Theme Polish', () {
    testWidgets('UserSplashPage renders cleanly at 320x640 with 1.25x text scale',
        (WidgetTester tester) async {
      configureNarrowViewport(tester);
      await pumpScaledInTheme(
        tester,
        child: const UserSplashPage(),
        dark: true,
        settleDuration: const Duration(milliseconds: 100),
      );
      expect(find.text('DHOLERA SMART CITY'), findsOneWidget);
      await unmountAndFlush(tester);
    });

    testWidgets(
        'UserAuthPage validates on CONTINUE tap and toggles sign-in & PIN visibility cleanly',
        (WidgetTester tester) async {
      configureNarrowViewport(tester);
      await pumpScaledInTheme(tester, child: const UserAuthPage(), dark: true);

      expect(find.text('INVESTOR SIGN UP'), findsOneWidget);
      await tester.ensureVisible(find.text('CONTINUE'));
      await tester.tap(find.text('CONTINUE'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Enter your full name.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.text('SIGN IN'));
      await tester.tap(find.text('SIGN IN'));
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.text('INVESTOR SIGN IN'), findsOneWidget);
      expect(find.text('PIN (4 DIGITS)'), findsOneWidget);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
      expect(tester.takeException(), isNull);

      await unmountAndFlush(tester);
    });

    for (final dark in [false, true]) {
      final modeLabel = dark ? 'dark' : 'light';

      testWidgets(
          'UserBottomNavBar switches all 4 tabs cleanly in $modeLabel theme at 320x640 (1.25x scale)',
          (WidgetTester tester) async {
        configureNarrowViewport(tester);
        await pumpScaledInTheme(
          tester,
          child: const UserBottomNavBar(),
          dark: dark,
        );

        expect(find.byType(NavigationDestination), findsNWidgets(4));
        for (final label in [
          'Intelligence',
          'Maps & Vault',
          'Investor Desk',
          'Discover',
        ]) {
          await tester.tap(find.text(label));
          await tester.pump(const Duration(milliseconds: 150));
          expect(tester.takeException(), isNull);
        }

        await unmountAndFlush(tester);
      });

      testWidgets(
          'Core user pages render without overflow in $modeLabel theme at 320x640 (1.25x scale)',
          (WidgetTester tester) async {
        configureNarrowViewport(tester);

        await pumpScaledInTheme(
          tester,
          child: const InvestorLandingPage(),
          dark: dark,
        );
        expect(find.byType(InvestorLandingPage), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const UpdatesPage(),
          dark: dark,
        );
        expect(find.byType(UpdatesPage), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const MapsVaultHubPage(),
          dark: dark,
        );
        expect(find.text('MAPS & VAULT'), findsOneWidget);
        expect(find.text('TP Schemes (1-6)'), findsOneWidget);
        expect(find.text('Gazettes & PDFs'), findsOneWidget);

        await tester.tap(find.text('Gazettes & PDFs'));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull);

        await pumpScaledInTheme(
          tester,
          child: const TpMapsPage(),
          dark: dark,
        );
        expect(find.byType(TpMapsPage), findsOneWidget);
        expect(find.text('EXPLORE OFFICIAL GAZZETE & MAP PDF'), findsNothing);

        await pumpScaledInTheme(
          tester,
          child: const VaultPage(),
          dark: dark,
        );
        expect(find.byType(VaultPage), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const InvestorProfilePage(),
          dark: dark,
        );
        expect(find.byType(InvestorProfilePage), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const SettingsPage(),
          dark: dark,
        );
        expect(find.byType(SettingsPage), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const AboutPage(),
          dark: dark,
        );
        expect(find.text('ABOUT DHOLERA'), findsOneWidget);

        await pumpScaledInTheme(
          tester,
          child: const ClearanceEnginePage(),
          dark: dark,
        );
        expect(find.byType(ClearanceEnginePage), findsOneWidget);

        final sampleProject = Project(
          id: 1,
          slug: 'dholera-tp1-plots',
          name: 'Dholera TP1 Residency',
          category: 'Residential',
          taglineKey: 'Prime NA Plots in Activation Zone',
          descKey: 'Verified Collector NA residential plotting near ABCD building.',
          plotSizes: '200 - 500 Sq.Yd',
          offering: 'NA / NOC Clear',
          roadWidth: '18m - 30m',
          zoning: 'Residential TP1',
          reraApproved: true,
        );
        await pumpScaledInTheme(
          tester,
          child: ProjectDetailPage(project: sampleProject),
          dark: dark,
        );
        expect(find.text('Dholera TP1 Residency'), findsOneWidget);
        expect(find.text('WHATSAPP INQUIRY'), findsOneWidget);

        await unmountAndFlush(tester);
      });
    }
  });
}
