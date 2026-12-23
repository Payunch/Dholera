// API Configuration for Dholera Platform (User & Admin Standalone Apps)

class ApiConfig {
  static const bool useLocalBackend =
      bool.fromEnvironment('USE_LOCAL_BACKEND', defaultValue: false);

  static const String localIp =
      String.fromEnvironment('LOCAL_BACKEND_IP', defaultValue: '10.0.2.2');

  static const String productionUrl =
      'https://api.dholeraplatform.com/api';

  static const String _overrideBaseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: '');

  // Admin WhatsApp / Helpline Numbers for contact
  static const String adminWhatsApp = '918200448270';
  static const String adminWhatsAppSecondary = '919265496846';

  static String get apiBaseUrl {
    if (_overrideBaseUrl.isNotEmpty) {
      return _overrideBaseUrl;
    }
    return useLocalBackend ? 'http://$localIp:3001/api' : productionUrl;
  }

  // Admin Auth Endpoints
  static String get loginEndpoint => '$apiBaseUrl/auth/mobile-login';
  static String get mobileRefreshEndpoint => '$apiBaseUrl/auth/mobile-refresh';
  static String get mobileLogoutEndpoint => '$apiBaseUrl/auth/mobile-logout';
  static String get logoutEndpoint => '$apiBaseUrl/auth/logout';
  static String get meEndpoint => '$apiBaseUrl/auth/me';
  static String get csrfTokenEndpoint => '$apiBaseUrl/auth/csrf-token';
  static String get sessionsEndpoint => '$apiBaseUrl/auth/sessions';

  // Leads endpoints
  static String get leadsEndpoint => '$apiBaseUrl/leads';
  static String get leadDetailEndpoint => '$apiBaseUrl/leads';
  static String get importLeadsEndpoint => '$apiBaseUrl/leads/import';
  static String get markAsReadEndpoint => '$apiBaseUrl/leads'; // + /:id/read

  // Export/Backup endpoints
  static String get exportLeadsEndpoint => '$apiBaseUrl/leads/export';
  static String get exportSessionsEndpoint =>
      '$apiBaseUrl/analytics/export/sessions';
  static String get exportUpdatesEndpoint =>
      '$apiBaseUrl/analytics/export/updates';
  static String get exportPdfsEndpoint => '$apiBaseUrl/analytics/export/pdfs';
  static String get systemBackupEndpoint => '$apiBaseUrl/leads/system/backup';
  static String get systemRestoreEndpoint => '$apiBaseUrl/leads/system/restore';

  // User Auth & Onboarding endpoints
  static String get registerRequestEndpoint =>
      '$apiBaseUrl/leads/register-request';
  static String get verifyRegistrationOtpEndpoint =>
      '$apiBaseUrl/leads/verify-registration-otp';
  static String get setupPasscodeEndpoint => '$apiBaseUrl/leads/setup-passcode';
  static String get loginWithPasscodeEndpoint =>
      '$apiBaseUrl/leads/login-with-passcode';
  static String get userSignupEndpoint => '$apiBaseUrl/user-auth/signup';
  static String get userLoginEndpoint => '$apiBaseUrl/user-auth/login';
  static String get userMeEndpoint => '$apiBaseUrl/user-auth/me';
  static String get userOnboardingEndpoint =>
      '$apiBaseUrl/user-auth/onboarding';
  static String get userConsentEndpoint => '$apiBaseUrl/user-auth/consent';
  static String get forgotPasswordEndpoint =>
      '$apiBaseUrl/user-auth/forgot-password';
  static String get resetPasswordEndpoint =>
      '$apiBaseUrl/user-auth/reset-password';

  // Updates endpoints
  static String get updatesEndpoint => '$apiBaseUrl/updates';

  // Analytics endpoints
  static String get analyticsEndpoint => '$apiBaseUrl/analytics';
  static String get detailedAnalyticsEndpoint =>
      '$apiBaseUrl/analytics/detailed';

  // PDF endpoints
  static String get pdfsEndpoint => '$apiBaseUrl/pdfs';

  // Settings endpoints
  static String get settingsEndpoint => '$apiBaseUrl/settings';
  static String get appInfoEndpoint => '$apiBaseUrl/settings/app-info';

  // Preferences & FCM endpoints
  static String get preferencesEndpoint => '$apiBaseUrl/preferences';
  static String get fcmTokenEndpoint => '$apiBaseUrl/preferences/fcm-token';
  static String get translationsEndpoint =>
      '$apiBaseUrl/preferences/translations';
}
