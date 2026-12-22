import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/leads/leads_bloc.dart';
import '../blocs/leads/leads_event.dart';
import '../blocs/localization/localization_bloc.dart';
import '../blocs/localization/localization_event.dart';
import '../blocs/localization/localization_state.dart';
import '../blocs/preferences/preferences_bloc.dart';
import '../blocs/theme/theme_bloc.dart';
import '../blocs/theme/theme_state.dart';
import '../config/app_target.dart';
import '../models/app_update.dart';
import '../pages/admin/admin_bottom_nav_bar.dart';
import '../pages/admin/admin_business_settings_page.dart';
import '../pages/admin/admin_login_page.dart';
import '../pages/admin/admin_splash_page.dart';
import '../pages/approvals_page.dart';
import '../pages/blog_editor_page.dart';
import '../pages/dashboard_page.dart';
import '../pages/leads_page.dart';
import '../pages/updates_page.dart';
import '../services/deep_link_service.dart';
import '../services/notification_service.dart';
import '../theme/board_theme.dart';
import '../widgets/offline_wrapper.dart';
import 'app_navigation.dart';

class AdminApp extends StatefulWidget {
  final Widget? homeOverride;

  const AdminApp({super.key, this.homeOverride});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthBloc _authBloc;
  late final ThemeBloc _themeBloc;
  late final LocalizationBloc _localizationBloc;
  late final PreferencesBloc _preferencesBloc;

  @override
  void initState() {
    super.initState();
    AppTargetConfig.current = AppTarget.admin;
    AppNavigation.authHomeBuilder = (_) => const AdminLoginPage();
    AppNavigation.authenticatedHomeBuilder = (_) => const AdminBottomNavBar();
    AppNavigation.adminBusinessSettingsBuilder =
        (_) => const AdminBusinessSettingsPage();
    AppNavigation.blogEditorLauncher = (
      context, {
      AppUpdate? update,
      bool initialExclusive = false,
    }) {
      return Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => BlogEditorPage(
            update: update,
            initialExclusive: initialExclusive,
          ),
        ),
      );
    };
    AppNavigation.notificationTapHandler = _handleAdminNotificationTap;

    _authBloc = AuthBloc()..add(AuthCheckRequested());
    _themeBloc = ThemeBloc();
    _localizationBloc = LocalizationBloc()..add(LoadTranslations());
    _preferencesBloc = PreferencesBloc();

    DeepLinkService().initialize(_navigatorKey);
    NotificationService.navigatorKey = _navigatorKey;
  }

  void _handleAdminNotificationTap(Map<String, dynamic> data) {
    final nav = _navigatorKey.currentState;
    if (nav == null) return;
    if (_authBloc.state.status != AuthStatus.authenticated ||
        _authBloc.state.role != AppRole.adminOwner) {
      nav.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminLoginPage()),
        (_) => false,
      );
      return;
    }

    final type = data['type']?.toString().toLowerCase() ?? '';
    if (type.startsWith('lead') || data['lead_id'] != null) {
      nav.push(MaterialPageRoute(builder: (_) => const LeadsPage()));
    } else if (type.startsWith('payment') || type.contains('approval')) {
      nav.push(MaterialPageRoute(builder: (_) => const ApprovalsPage()));
    } else if (type == 'insight') {
      nav.push(MaterialPageRoute(builder: (_) => const UpdatesPage()));
    } else {
      nav.push(MaterialPageRoute(builder: (_) => const DashboardPage()));
    }
  }

  ThemeData _buildAdminTheme(ThemeState themeState) {
    final isDark = themeState.boardTheme == AppBoardTheme.blueBoard;
    final base = isDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    return base.copyWith(
      primaryColor: Colors.amber,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      cardColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      colorScheme: base.colorScheme.copyWith(
        primary: Colors.amber,
        secondary: const Color(0xFF1E293B),
        surface: isDark ? const Color(0xFF0F172A) : Colors.white,
      ),
    );
  }

  @override
  void dispose() {
    _authBloc.close();
    _themeBloc.close();
    _localizationBloc.close();
    _preferencesBloc.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _authBloc),
        BlocProvider.value(value: _themeBloc),
        BlocProvider.value(value: _localizationBloc),
        BlocProvider.value(value: _preferencesBloc),
      ],
      child: BlocBuilder<LocalizationBloc, LocalizationState>(
        builder: (context, localizationState) {
          return BlocBuilder<ThemeBloc, ThemeState>(
            builder: (context, themeState) {
              return MaterialApp(
                navigatorKey: _navigatorKey,
                title: AppTargetConfig.appTitle,
                debugShowCheckedModeBanner: false,
                theme: _buildAdminTheme(themeState),
                locale: localizationState.locale,
                builder: (context, child) {
                  return BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) {
                      final isAdminAuth =
                          authState.status == AuthStatus.authenticated &&
                              authState.role == AppRole.adminOwner;
                      final content =
                          OfflineWrapper(child: child ?? const SizedBox());
                      if (!isAdminAuth) {
                        return content;
                      }
                      return BlocProvider(
                        create: (_) =>
                            LeadsBloc()..add(const FetchLeadsRequested()),
                        child: content,
                      );
                    },
                  );
                },
                home: widget.homeOverride ?? const AdminSplashPage(),
              );
            },
          );
        },
      ),
    );
  }
}
