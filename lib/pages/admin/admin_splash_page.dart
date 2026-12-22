import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../services/api_service.dart';
import '../../services/app_update_service.dart';
import 'admin_bottom_nav_bar.dart';
import 'admin_login_page.dart';

class AdminSplashPage extends StatefulWidget {
  const AdminSplashPage({super.key});

  @override
  State<AdminSplashPage> createState() => _AdminSplashPageState();
}

class _AdminSplashPageState extends State<AdminSplashPage> {
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    try {
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;

      await AppUpdateService()
          .checkForUpdates(context, silent: true, forcePrompt: false);
      if (!mounted) return;

      int waitCount = 0;
      while (mounted &&
          context.read<AuthBloc>().state.status == AuthStatus.loading &&
          waitCount < 15) {
        await Future.delayed(const Duration(milliseconds: 200));
        waitCount++;
      }

      if (!mounted) return;

      final authState = context.read<AuthBloc>().state;
      if (authState.status == AuthStatus.authenticated &&
          authState.role == AppRole.adminOwner) {
        _replacePage(const AdminBottomNavBar());
        return;
      }

      final token = await _apiService.getAuthToken();
      final info = await _apiService.getUserInfo();
      if (!mounted) return;
      if (token != null &&
          token.isNotEmpty &&
          info['role'] == AppRole.adminOwner.name) {
        _replacePage(const AdminBottomNavBar());
      } else {
        _replacePage(const AdminLoginPage());
      }
    } catch (e) {
      debugPrint('AdminSplash Navigation Error: $e');
      if (mounted) {
        _replacePage(const AdminLoginPage());
      }
    }
  }

  void _replacePage(Widget page) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF020617),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.amber.withValues(alpha: 0.45),
                  width: 1.5,
                ),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Colors.amber,
                size: 52,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'DHOLERA ADMIN CONSOLE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
                letterSpacing: 2.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Executive Operations & CRM Terminal',
              style: TextStyle(color: Colors.white60, fontSize: 12),
            ),
            const SizedBox(height: 32),
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.amber),
            ),
          ],
        ),
      ),
    );
  }
}
