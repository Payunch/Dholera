import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dholera_admin_flutter/apps/app_navigation.dart';
import 'package:dholera_admin_flutter/apps/user_app.dart';
import 'package:dholera_admin_flutter/blocs/localization/localization_bloc.dart';
import 'package:dholera_admin_flutter/blocs/localization/localization_event.dart';
import 'package:dholera_admin_flutter/config/app_target.dart';
import 'package:dholera_admin_flutter/firebase_options.dart';
import 'package:dholera_admin_flutter/models/project.dart';
import 'package:dholera_admin_flutter/pages/about_page.dart';
import 'package:dholera_admin_flutter/pages/clearance_engine_page.dart';
import 'package:dholera_admin_flutter/pages/investor_landing_page.dart';
import 'package:dholera_admin_flutter/pages/investor_profile_page.dart';
import 'package:dholera_admin_flutter/pages/maps_vault_hub_page.dart';
import 'package:dholera_admin_flutter/pages/plots_for_sale_page.dart';
import 'package:dholera_admin_flutter/pages/project_detail_page.dart';
import 'package:dholera_admin_flutter/pages/projects_page.dart';
import 'package:dholera_admin_flutter/pages/settings_page.dart';
import 'package:dholera_admin_flutter/pages/tp_maps_page.dart';
import 'package:dholera_admin_flutter/pages/updates_page.dart';
import 'package:dholera_admin_flutter/pages/user/investor_onboarding_setup_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_auth_page.dart';
import 'package:dholera_admin_flutter/pages/user/user_bottom_nav_bar.dart';
import 'package:dholera_admin_flutter/pages/user/user_splash_page.dart';
import 'package:dholera_admin_flutter/pages/vault_page.dart';
import 'package:firebase_core/firebase_core.dart';
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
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

class _MockApiHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _MockHttpClient();
}

class _MockHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;
  @override
  Duration? connectionTimeout;
  @override
  Duration idleTimeout = const Duration(seconds: 15);
  @override
  int? maxConnectionsPerHost;
  @override
  String? userAgent;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async {
    return _MockHttpClientRequest(url);
  }

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);
  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);
  @override
  Future<HttpClientRequest> putUrl(Uri url) => openUrl('PUT', url);
  @override
  Future<HttpClientRequest> deleteUrl(Uri url) => openUrl('DELETE', url);
  @override
  Future<HttpClientRequest> patchUrl(Uri url) => openUrl('PATCH', url);
  @override
  Future<HttpClientRequest> headUrl(Uri url) => openUrl('HEAD', url);
  @override
  Future<HttpClientRequest> open(String method, String host, int port, String path) =>
      openUrl(method, Uri(scheme: 'https', host: host, port: port, path: path));
  @override
  Future<HttpClientRequest> get(String host, int port, String path) => open('GET', host, port, path);
  @override
  Future<HttpClientRequest> post(String host, int port, String path) => open('POST', host, port, path);
  @override
  Future<HttpClientRequest> put(String host, int port, String path) => open('PUT', host, port, path);
  @override
  Future<HttpClientRequest> delete(String host, int port, String path) => open('DELETE', host, port, path);
  @override
  Future<HttpClientRequest> patch(String host, int port, String path) => open('PATCH', host, port, path);
  @override
  Future<HttpClientRequest> head(String host, int port, String path) => open('HEAD', host, port, path);

  @override
  void addCredentials(Uri url, String realm, HttpClientCredentials credentials) {}
  @override
  void addProxyCredentials(String host, int port, String realm, HttpClientCredentials credentials) {}
  @override
  set authenticate(Future<bool> Function(Uri url, String scheme, String? realm)? f) {}
  @override
  set authenticateProxy(Future<bool> Function(String host, int port, String scheme, String? realm)? f) {}
  @override
  set badCertificateCallback(bool Function(X509Certificate cert, String host, int port)? callback) {}
  @override
  void close({bool force = false}) {}
  @override
  set connectionFactory(Future<ConnectionTask<Socket>> Function(Uri url, String? proxyHost, int? proxyPort)? f) {}
  @override
  set findProxy(String Function(Uri url)? f) {}
  @override
  set keyLog(Function(String line)? callback) {}
}

class _MockHttpClientRequest implements HttpClientRequest {
  final Uri url;
  _MockHttpClientRequest(this.url);

  @override
  Encoding encoding = utf8;
  @override
  final HttpHeaders headers = _MockHttpHeaders();
  @override
  bool bufferOutput = true;
  @override
  int contentLength = -1;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;

  @override
  HttpConnectionInfo? get connectionInfo => null;
  @override
  List<Cookie> get cookies => [];
  @override
  Future<HttpClientResponse> get done => close();
  @override
  String get method => 'GET';
  @override
  Uri get uri => url;

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}
  @override
  void add(List<int> data) {}
  @override
  void addError(Object error, [StackTrace? stackTrace]) {}
  @override
  Future addStream(Stream<List<int>> stream) async {}
  @override
  Future<HttpClientResponse> close() async => _MockHttpClientResponse(url);
  @override
  Future flush() async {}
  @override
  void write(Object? object) {}
  @override
  void writeAll(Iterable objects, [String separator = '']) {}
  @override
  void writeCharCode(int charCode) {}
  @override
  void writeln([Object? object = '']) {}
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  bool chunkedTransferEncoding = false;
  @override
  int contentLength = -1;
  @override
  ContentType? contentType;
  @override
  DateTime? date;
  @override
  DateTime? expires;
  @override
  String? host;
  @override
  DateTime? ifModifiedSince;
  @override
  bool persistentConnection = true;
  @override
  int? port;

  @override
  List<String>? operator [](String name) => null;
  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  void clear() {}
  @override
  void forEach(void Function(String name, List<String> values) action) {}
  @override
  void noFolding(String name) {}
  @override
  void remove(String name, Object value) {}
  @override
  void removeAll(String name) {}
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}
  @override
  String? value(String name) => null;
}

class _MockHttpClientResponse extends Stream<List<int>> implements HttpClientResponse {
  final Uri url;
  late final List<int> _bodyBytes;

  _MockHttpClientResponse(this.url) {
    final p = url.path;
    dynamic payload;
    if (p.contains('/updates')) {
      payload = [
        {
          'id': 1,
          'title': 'Dholera International Airport Cargo Terminal & Activation Zone Milestone Update 2026',
          'content': '<p>Detailed update on Dholera SIR progress.</p>',
          'category': 'Infrastructure',
          'published': true,
          'isExclusive': true,
          'publishedAt': '2026-12-20T10:00:00.000Z',
          'createdAt': '2026-12-20T10:00:00.000Z',
          'slug': 'dholera-airport-milestone',
        },
      ];
    } else if (p.contains('/projects')) {
      payload = [
        {
          'id': 1,
          'slug': 'dholera-tp1-residency',
          'name': 'Dholera TP1 Residency & Commercial Plots',
          'category': 'Residential',
          'taglineKey': 'Prime Collector NA Plots near ABCD Building',
          'descKey': 'Verified residential and commercial plots in TP1.',
          'plotSizes': '200 - 500 Sq.Yd',
          'offering': 'NA / NOC Clear',
          'roadWidth': '18m - 30m',
          'zoning': 'Residential TP1',
          'reraApproved': true,
          'location': 'TP 1, Activation Area, Dholera SIR',
        },
      ];
    } else if (p.contains('/tp-maps')) {
      payload = [
        {'id': 1, 'name': 'TP Scheme 1 (Activation Area)', 'zone': 'TP1', 'description': 'Main activation zone'},
      ];
    } else if (p.contains('/vault')) {
      payload = [
        {'id': 1, 'title': 'DSIRDA Gazette Notification 2026', 'category': 'Gazette', 'fileUrl': 'https://example.com/a.pdf'},
      ];
    } else {
      payload = {'success': true};
    }
    _bodyBytes = utf8.encode(jsonEncode(payload));
  }

  @override
  int get statusCode => 200;
  @override
  String get reasonPhrase => 'OK';
  @override
  int get contentLength => _bodyBytes.length;
  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;
  @override
  bool get persistentConnection => false;
  @override
  bool get isRedirect => false;
  @override
  List<RedirectInfo> get redirects => [];
  @override
  HttpHeaders get headers => _MockHttpHeaders();
  @override
  List<Cookie> get cookies => [];
  @override
  X509Certificate? get certificate => null;
  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  Future<Socket> detachSocket() => throw UnimplementedError();
  @override
  Future<HttpClientResponse> redirect([String? method, Uri? url, bool? followLoops]) =>
      throw UnimplementedError();

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable([_bodyBytes]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    HttpOverrides.global = _MockApiHttpOverrides();
    GoogleFonts.config.allowRuntimeFetching = false;
    HydratedBloc.storage = _InMemoryHydratedStorage();
    SharedPreferences.setMockInitialValues(<String, Object>{});
    setupFirebaseCoreMocks();
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    } catch (_) {}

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

  Future<void> probeWidget(
    WidgetTester tester,
    String label,
    Widget child, {
    Size size = const Size(300, 560),
    double textScale = 1.5,
    bool scroll = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final captured = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) {
      captured.add(d.toString());
    };

    try {
      await tester.pumpWidget(
        UserApp(
          homeOverride: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: child,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      if (scroll) {
        final scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().isNotEmpty) {
          for (int i = 0; i < 4; i++) {
            await tester.drag(scrollables.first, const Offset(0, -350));
            await tester.pump(const Duration(milliseconds: 150));
          }
        }
      }
    } finally {
      FlutterError.onError = prev;
    }

    if (captured.isNotEmpty) {
      fail('[$label] ${captured.join('\n---\n')}');
    }
  }

  Future<void> unmountAndFlush(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  }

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
    location: 'TP 1, Dholera SIR',
  );

  final pages = <String, Widget Function()>{
    'UserSplashPage': () => const UserSplashPage(),
    'UserAuthPage': () => const UserAuthPage(),
    'InvestorOnboardingSetupPage': () => const InvestorOnboardingSetupPage(),
    'UserBottomNavBar': () => const UserBottomNavBar(),
    'InvestorLandingPage': () => const InvestorLandingPage(),
    'UpdatesPage': () => const UpdatesPage(),
    'MapsVaultHubPage': () => const MapsVaultHubPage(),
    'TpMapsPage': () => const TpMapsPage(),
    'VaultPage': () => const VaultPage(),
    'InvestorProfilePage': () => const InvestorProfilePage(),
    'SettingsPage': () => const SettingsPage(),
    'ProjectsPage': () => const ProjectsPage(),
    'ProjectDetailPage': () => ProjectDetailPage(project: sampleProject),
    'PlotsForSalePage': () => const PlotsForSalePage(),
    'ClearanceEnginePage': () => const ClearanceEnginePage(),
    'AboutPage': () => const AboutPage(),
  };

  for (final entry in pages.entries) {
    testWidgets('Populated 300x560 1.5x probe: ${entry.key}', (WidgetTester tester) async {
      await probeWidget(
        tester,
        entry.key,
        entry.value(),
        scroll: entry.key != 'UserSplashPage' && entry.key != 'UserBottomNavBar',
      );
      await unmountAndFlush(tester);
    });
  }

  testWidgets('InvestorLandingPage full scroll at 300x560 1.5x scale', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(300, 560);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final captured = <String>[];
    final prev = FlutterError.onError;
    FlutterError.onError = (d) => captured.add(d.toString());
    try {
      await tester.pumpWidget(
        const UserApp(
          homeOverride: MediaQuery(
            data: MediaQueryData(size: Size(300, 560), textScaler: TextScaler.linear(1.5)),
            child: InvestorLandingPage(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      final scrollables = find.byType(Scrollable);
      expect(scrollables, findsWidgets);
      for (int i = 0; i < 15; i++) {
        await tester.drag(scrollables.first, const Offset(0, -350));
        await tester.pump(const Duration(milliseconds: 120));
      }
    } finally {
      FlutterError.onError = prev;
    }
    if (captured.isNotEmpty) {
      fail('[InvestorLandingPage full scroll] ${captured.first}');
    }
    await unmountAndFlush(tester);
  });

  testWidgets('SettingsPage at 320x480 1.5x scale in gu and hi locales', (WidgetTester tester) async {
    for (final lang in ['hi', 'gu']) {
      tester.view.physicalSize = const Size(320, 480);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final captured = <String>[];
      final prev = FlutterError.onError;
      FlutterError.onError = (d) => captured.add(d.toString());
      try {
        await tester.pumpWidget(
          const UserApp(
            homeOverride: MediaQuery(
              data: MediaQueryData(size: Size(320, 480), textScaler: TextScaler.linear(1.5)),
              child: SettingsPage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        final element = tester.element(find.byType(SettingsPage));
        element.read<LocalizationBloc>().add(LocalizationChanged(Locale(lang)));
        await tester.pump(const Duration(milliseconds: 300));
      } finally {
        FlutterError.onError = prev;
      }
      if (captured.isNotEmpty) {
        fail('[SettingsPage lang=$lang @320x480] ${captured.first}');
      }
      await unmountAndFlush(tester);
    }
  });
}
