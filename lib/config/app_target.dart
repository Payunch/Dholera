enum AppTarget { user, admin }

class AppTargetConfig {
  static AppTarget current = AppTarget.user;

  static bool get isUser => current == AppTarget.user;
  static bool get isAdmin => current == AppTarget.admin;

  static String get appTitle =>
      isAdmin ? 'Dholera Admin Console' : 'Dholera Smart City';

  static String get hydratedStorageSubdir =>
      isAdmin ? 'hydrated_admin' : 'hydrated_user';

  static String get fcmTopic => isAdmin ? 'admin_alerts' : 'investors';
}
