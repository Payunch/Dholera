import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/localization/localization_bloc.dart';
import '../blocs/localization/localization_event.dart';
import '../blocs/localization/localization_state.dart';
import '../blocs/preferences/preferences_bloc.dart';
import '../blocs/theme/theme_bloc.dart';
import '../blocs/theme/theme_state.dart';
import '../config/app_target.dart';
import '../models/app_update.dart';
import '../pages/update_detail_page.dart';
import '../pages/updates_page.dart';
import '../pages/user/user_auth_page.dart';
import '../pages/user/user_bottom_nav_bar.dart';
import '../pages/user/user_splash_page.dart';
import '../services/deep_link_service.dart';
import '../services/notification_service.dart';
import '../widgets/offline_wrapper.dart';
import 'app_navigation.dart';

class UserApp extends StatefulWidget {
  final Widget? homeOverride;

  const UserApp({super.key, this.homeOverride});

  @override
  State<UserApp> createState() => _UserAppState();
}

class _UserAppState extends State<UserApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final AuthBloc _authBloc;
  late final ThemeBloc _themeBloc;
  late final LocalizationBloc _localizationBloc;
  late final PreferencesBloc _preferencesBloc;

  @override
  void initState() {
    super.initState();
    AppTargetConfig.current = AppTarget.user;
    AppNavigation.authHomeBuilder = (_) => const UserAuthPage();
    AppNavigation.authenticatedHomeBuilder = (_) => const UserBottomNavBar();
    AppNavigation.adminBusinessSettingsBuilder = null;
    AppNavigation.blogEditorLauncher = null;
    AppNavigation.notificationTapHandler = _handleUserNotificationTap;

    _authBloc = AuthBloc()..add(AuthCheckRequested());
    _themeBloc = ThemeBloc();
    _localizationBloc = LocalizationBloc()..add(LoadTranslations());
    _preferencesBloc = PreferencesBloc();

    DeepLinkService().initialize(_navigatorKey);
    NotificationService.navigatorKey = _navigatorKey;
  }

  void _handleUserNotificationTap(Map<String, dynamic> data) {
    final nav = _navigatorKey.currentState;
    if (nav == null) return;

    final idStr = data['id']?.toString();
    final slug = data['slug']?.toString();
    final title = data['title']?.toString() ?? 'Intelligence Report';
    final imageUrl = data['imageUrl']?.toString();

    if (idStr != null && int.tryParse(idStr) != null) {
      final update = AppUpdate(
        id: int.parse(idStr),
        title: title,
        content: '',
        category: data['category']?.toString() ?? 'Industrial',
        published: true,
        publishedAt: DateTime.now(),
        createdAt: DateTime.now(),
        slug: slug,
        imageUrl: imageUrl,
      );
      nav.push(
        MaterialPageRoute(
          builder: (_) => UpdateDetailPage(update: update, isAdmin: false),
        ),
      );
    } else {
      nav.push(
        MaterialPageRoute(builder: (_) => const UpdatesPage()),
      );
    }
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
                theme: themeState.colors.toThemeData(),
                locale: localizationState.locale,
                builder: (context, child) =>
                    OfflineWrapper(child: child ?? const SizedBox()),
                home: widget.homeOverride ?? const UserSplashPage(),
              );
            },
          );
        },
      ),
    );
  }
}
