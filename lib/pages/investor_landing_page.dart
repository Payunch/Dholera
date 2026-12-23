import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../blocs/auth/auth_bloc.dart';
import '../blocs/localization/localization_bloc.dart';
import '../blocs/localization/localization_state.dart';
import '../models/app_update.dart';
import '../services/api_service.dart';
import '../services/app_update_service.dart';
import '../services/notification_service.dart';
import 'app_exclusive_news_page.dart';
import 'privacy_policy_page.dart';
import 'settings_page.dart';
import 'terms_page.dart';
import 'update_detail_page.dart';
import 'updates_page.dart';
import 'user/investor_onboarding_setup_page.dart';

class InvestorLandingPage extends StatefulWidget {
  final bool isActive;
  const InvestorLandingPage({super.key, this.isActive = true});

  @override
  State<InvestorLandingPage> createState() => _InvestorLandingPageState();
}

class _InvestorLandingPageState extends State<InvestorLandingPage> {
  final ApiService _apiService = ApiService();
  StreamSubscription? _notificationSubscription;
  List<AppUpdate> _latestInsights = [];
  bool _onboardingLoaded = false;
  bool _onboardingCompleted = true;
  Map<String, dynamic>? _investorPreferences;

  @override
  void initState() {
    super.initState();
    _fetchInsights();
    _fetchOnboardingStatus();
    _setupNotificationListener();
    _apiService.trackActivity('Investor Home');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppUpdateService().checkForUpdates(context, silent: true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant InvestorLandingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _fetchInsights();
    }
  }

  void _setupNotificationListener() {
    _notificationSubscription = NotificationService.dataStream.listen((data) {
      if (!mounted) return;

      final notificationType = data['type']?.toString();
      if (notificationType != 'insight') {
        return;
      }

      _fetchInsights();
      _fetchOnboardingStatus();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            data['title']?.toString() ?? 'A new update is available',
          ),
          backgroundColor: const Color(0xFFFF7A00),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'VIEW',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UpdatesPage()),
            ),
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkAndNotifyNewInsight(AppUpdate newest) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastId = prefs.getInt('last_notified_blog_id') ?? 0;
      if (lastId != 0 && newest.id > lastId) {
        await prefs.setInt('last_notified_blog_id', newest.id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.bolt, color: Colors.amber, size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'NEW INTELLIGENCE UPDATE',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.0,
                          color: Colors.amber,
                        ),
                      ),
                      Text(
                        newest.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Color(0xFFFF7A00), width: 1.5),
            ),
            duration: const Duration(seconds: 8),
            action: SnackBarAction(
              label: 'READ',
              textColor: const Color(0xFFFF7A00),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => UpdateDetailPage(update: newest),
                ),
              ),
            ),
          ),
        );
      } else if (lastId == 0) {
        await prefs.setInt('last_notified_blog_id', newest.id);
      }
    } catch (_) {}
  }

  Future<void> _fetchOnboardingStatus() async {
    try {
      final cached = await _apiService.getCachedOnboarding();
      if (mounted && cached != null) {
        final onboarding = cached['onboarding'];
        final prefs = cached['preferences'] ?? cached['investor_preferences'];
        setState(() {
          _onboardingLoaded = true;
          _onboardingCompleted =
              onboarding is Map && onboarding['completedAt'] != null;
          if (prefs is Map) {
            _investorPreferences = Map<String, dynamic>.from(prefs);
          }
        });
      }
      final resp = await _apiService.getUserOnboarding();
      if (!mounted) return;
      if (resp['success'] == true) {
        final onboarding = resp['onboarding'];
        final prefs = resp['preferences'] ??
            (onboarding is Map ? onboarding['preferences'] : null);
        setState(() {
          _onboardingLoaded = true;
          _onboardingCompleted =
              onboarding is Map && onboarding['completedAt'] != null;
          if (prefs is Map) {
            _investorPreferences = Map<String, dynamic>.from(prefs);
          }
        });
      } else if (!_onboardingLoaded) {
        setState(() {
          _onboardingLoaded = true;
          _onboardingCompleted = false;
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchInsights() async {
    try {
      final lang = context.read<LocalizationBloc>().state.locale.languageCode;
      final updatesResponse = await _apiService.getUpdates(
        lang: lang,
        audience: 'app',
        exclusiveOnly: true,
      );

      if (mounted) {
        setState(() {
          if (updatesResponse['success'] == true) {
            final allUpdates = AppUpdate.fromList(updatesResponse['updates'])
                .where((u) => u.published)
                .toList();
            final daily8Am = allUpdates
                .where((u) => (u.tags ?? '').contains('exclusive_day_'))
                .toList();
            _latestInsights = daily8Am.isNotEmpty ? daily8Am : allUpdates;
            if (_latestInsights.isNotEmpty) {
              _checkAndNotifyNewInsight(_latestInsights.first);
            }
          }
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return BlocBuilder<LocalizationBloc, LocalizationState>(
      builder: (context, state) {
        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
          body: RefreshIndicator(
            color: const Color(0xFFFF7A00),
            onRefresh: () async {
              await _fetchInsights();
              await _fetchOnboardingStatus();
            },
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: (MediaQuery.sizeOf(context).height * 0.38)
                      .clamp(270.0, 400.0),
                  floating: false,
                  pinned: true,
                  backgroundColor: const Color(0xFF0B132B),
                  foregroundColor: Colors.white,
                  actions: [
                    IconButton(
                      tooltip: 'Settings',
                      icon: const Icon(Icons.settings_outlined,
                          color: Colors.white),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsPage()),
                      ),
                    ),
                  ],
                  flexibleSpace: LayoutBuilder(
                    builder: (context, constraints) {
                      final topPadding = MediaQuery.paddingOf(context).top;
                      final isCollapsed = constraints.biggest.height <=
                          kToolbarHeight + topPadding + 28;
                      return FlexibleSpaceBar(
                        centerTitle: true,
                        title: AnimatedOpacity(
                          opacity: isCollapsed ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            state.translate('dholera_platform'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        background: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              'assets/images/dholera-expressway-connectivity-2026.jpg',
                              fit: BoxFit.cover,
                            ),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.25),
                                    Colors.black.withValues(alpha: 0.65),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeAndOnboardingCard(context),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildSectionTitle(
                                context,
                                'Exclusive Content',
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const AppExclusiveNewsPage(),
                                ),
                              ),
                              child: const Text(
                                'SEE ALL',
                                style: TextStyle(
                                  color: Color(0xFFFF7A00),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _buildLatestNewsBanner(context),
                        if (_latestInsights.length > 1) ...[
                          const SizedBox(height: 18),
                          ..._latestInsights
                              .skip(1)
                              .map((u) => _buildInsightCard(context, u)),
                        ],
                        const SizedBox(height: 24),
                        Center(
                          child: Wrap(
                            spacing: 16,
                            children: [
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PrivacyPolicyPage(),
                                  ),
                                ),
                                child: Text(
                                  'Privacy Policy',
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const TermsPage(),
                                  ),
                                ),
                                child: Text(
                                  'Terms of Service',
                                  style: TextStyle(
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWelcomeAndOnboardingCard(BuildContext context) {
    final userName = context.watch<AuthBloc>().state.userName ?? 'Investor';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final goal = _investorPreferences?['goal']?.toString();
    final tp = _investorPreferences?['preferredTp']?.toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: !_onboardingCompleted
              ? const Color(0xFFFF7A00).withValues(alpha: 0.45)
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor:
                    const Color(0xFFFF7A00).withValues(alpha: 0.14),
                child: const Icon(
                  Icons.verified_user_rounded,
                  color: Color(0xFFFF7A00),
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, $userName',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color:
                            isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _onboardingCompleted && goal != null
                          ? '$goal${tp != null ? ' • $tp' : ''}'
                          : 'Complete your 60-second investor profile for tailored TP updates',
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? Colors.grey[400] : Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_onboardingLoaded && !_onboardingCompleted) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final updated = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => InvestorOnboardingSetupPage(
                        isEditing: true,
                        initialPreferences: _investorPreferences,
                      ),
                    ),
                  );
                  if (updated == true) {
                    await _fetchOnboardingStatus();
                  }
                },
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('COMPLETE INVESTOR SETUP'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF7A00),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Container(
          width: 4,
          height: 20,
          decoration: BoxDecoration(
            color: const Color(0xFFFF7A00),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard(BuildContext context, AppUpdate update) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UpdateDetailPage(update: update, isAdmin: false),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (update.resolvedImageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                child: Image.network(
                  update.resolvedImageUrl!,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Image.asset(
                    'assets/images/ui_infrastructure.png',
                    height: 150,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                              : Colors.blue[50],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          update.category.toUpperCase(),
                          style: TextStyle(
                            color: isDark ? Colors.lightBlue[200] : Colors.blue[700],
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat('MMM dd').format(update.createdAt),
                        style: TextStyle(
                          color: isDark ? Colors.grey[400] : Colors.grey[500],
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    update.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    update.content.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ').trim(),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey[600],
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestNewsBanner(BuildContext context) {
    final update = _latestInsights.isNotEmpty ? _latestInsights.first : null;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => update != null
              ? UpdateDetailPage(update: update, isAdmin: false)
              : const AppExclusiveNewsPage(),
        ),
      ),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 190),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0B1020), Color(0xFF172554)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.16),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Flexible(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          '8 AM DAILY EXCLUSIVE',
                          style: TextStyle(
                            color: Color(0xFFFF7A00),
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      if (update?.isExclusive == true)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'APP ONLY',
                            style: TextStyle(
                              color: Colors.amber,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.0,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.notifications_active_outlined,
                  color: Colors.orange.shade200,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              update?.title ?? 'App-Exclusive Dholera Intelligence',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w900,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              update == null
                  ? 'Tap to view priority investor circulars, infrastructure milestones, and market alerts.'
                  : update.content
                      .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
                      .trim(),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13.5,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    update != null
                        ? DateFormat('dd MMM yyyy').format(update.createdAt)
                        : 'App-Exclusive Intelligence Feed',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  color: Color(0xFFFF7A00),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

}
