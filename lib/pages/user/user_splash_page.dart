import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../blocs/preferences/preferences_bloc.dart';
import '../../services/api_service.dart';
import '../../services/app_update_service.dart';
import '../language_page.dart';
import '../onboarding_page.dart';
import 'user_auth_page.dart';
import 'user_bottom_nav_bar.dart';

class UserSplashPage extends StatefulWidget {
  const UserSplashPage({super.key});

  @override
  State<UserSplashPage> createState() => _UserSplashPageState();
}

class _UserSplashPageState extends State<UserSplashPage> {
  final ApiService _apiService = ApiService();
  bool _updateGateChecked = false;

  @override
  void initState() {
    super.initState();
    _navigateToNext();
  }

  Future<void> _navigateToNext() async {
    try {
      await Future.delayed(const Duration(seconds: 2));
      if (!mounted) return;

      if (!_updateGateChecked) {
        _updateGateChecked = true;
        await AppUpdateService()
            .checkForUpdates(context, silent: true, forcePrompt: true);
        if (!mounted) return;
      }

      int waitCount = 0;
      while (mounted &&
          context.read<AuthBloc>().state.status == AuthStatus.loading &&
          waitCount < 15) {
        await Future.delayed(const Duration(milliseconds: 200));
        waitCount++;
      }

      if (!mounted) return;

      final prefState = context.read<PreferencesBloc>().state;
      final authState = context.read<AuthBloc>().state;

      if (!prefState.isLanguageSelected) {
        _replacePage(const LanguagePage());
      } else if (!prefState.isOnboardingDone) {
        _replacePage(const OnboardingPage());
      } else if (authState.status == AuthStatus.authenticated &&
          authState.role == AppRole.userInvestor) {
        _replacePage(const UserBottomNavBar());
      } else {
        final token = await _apiService.getAuthToken();
        final info = await _apiService.getUserInfo();
        if (!mounted) return;
        if (token != null &&
            token.isNotEmpty &&
            info['role'] == AppRole.userInvestor.name) {
          _replacePage(const UserBottomNavBar());
        } else {
          _replacePage(const UserAuthPage());
        }
      }
    } catch (e) {
      debugPrint('UserSplash Navigation Error: $e');
      if (mounted) {
        _replacePage(const UserAuthPage());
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
      backgroundColor: const Color(0xFF0B132B),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Hero(
                  tag: 'splash_images',
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/futuristic_dholera.png',
                            height: 80,
                            width: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.image,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/strategic-location.png',
                            height: 80,
                            width: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.image,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/dholerasirGujrat.webp',
                            height: 80,
                            width: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.image,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'DHOLERA SMART CITY',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2.2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Investor Intelligence & Verified Maps',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 32),
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF7A00)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
