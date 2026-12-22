import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import '../pages/secure_pdf_viewer_page.dart';

class DeepLinkService {
  static final DeepLinkService _instance = DeepLinkService._internal();
  factory DeepLinkService() => _instance;
  DeepLinkService._internal();

  final _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;

  void initialize(GlobalKey<NavigatorState> navigatorKey) {
    // 1. Handle links when app is already open
    _linkSubscription = _appLinks.uriLinkStream.listen((uri) {
      _handleUri(uri, navigatorKey);
    });

    // 2. Handle links that opened the app
    _appLinks.getInitialLink().then((uri) {
      if (uri != null) _handleUri(uri, navigatorKey);
    });
  }

  void _handleUri(Uri uri, GlobalKey<NavigatorState> navigatorKey) async {
    final path = uri.path;

    if (path.contains('/pdf/view/')) {
      final idStr = path.split('/').last;
      final id = int.tryParse(idStr);
      if (id != null) {
        await navigatorKey.currentState?.push(
          MaterialPageRoute(builder: (_) => SecurePdfViewerPage(pdfId: id, title: 'Secured Document')),
        );
      }
    }
  }

  void dispose() {
    _linkSubscription?.cancel();
  }
}
