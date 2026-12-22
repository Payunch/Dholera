import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/localization/localization_bloc.dart';
import '../blocs/localization/localization_state.dart';
import '../models/app_update.dart';
import '../models/project.dart';
import '../services/api_service.dart';
import '../services/notification_service.dart';
import '../services/app_update_service.dart';
import 'projects_page.dart';
import 'project_detail_page.dart';
import 'tp_maps_page.dart';
import 'clearance_engine_page.dart';
import 'airport_page.dart';
import 'infrastructure_page.dart';
import 'update_detail_page.dart';
import 'portals_page.dart';
import 'government_schemes_page.dart';
import 'investment_guide_page.dart';
import 'plots_for_sale_page.dart';
import 'smart_city_page.dart';
import 'updates_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'travel_lifestyle_page.dart';
import 'privacy_policy_page.dart';
import 'terms_page.dart';
import 'settings_page.dart';
import 'app_exclusive_news_page.dart';
import 'user/investor_onboarding_setup_page.dart';

class InvestorLandingPage extends StatefulWidget {
  const InvestorLandingPage({super.key});

  @override
  State<InvestorLandingPage> createState() => _InvestorLandingPageState();
}

class _InvestorLandingPageState extends State<InvestorLandingPage> {
  final ApiService _apiService = ApiService();
  StreamSubscription? _notificationSubscription;
  List<AppUpdate> _latestInsights = [];
  List<Project> _featuredProjects = [];
  bool _isInsightsLoading = true;
  bool _onboardingLoaded = false;
  bool _onboardingCompleted = true;
  Map<String, dynamic>? _investorPreferences;

  // Site visit form state
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _phone = '';
  DateTime? _visitDate;
  bool _isSubmitting = false;
  bool _isSubmitSuccess = false;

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
          backgroundColor: Colors.orange,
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
                MaterialPageRoute(builder: (_) => UpdateDetailPage(update: newest)),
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
      final updatesResponse = await _apiService.getUpdates(lang: lang, audience: 'app');
      final projectsResponse = await _apiService.getProjects();

      if (mounted) {
        setState(() {
          if (updatesResponse['success'] == true) {
            final allUpdates = AppUpdate.fromList(updatesResponse['updates']);
            _latestInsights = allUpdates
                .where((u) => u.published)
                .take(3)
                .toList();
            if (_latestInsights.isNotEmpty) {
              _checkAndNotifyNewInsight(_latestInsights.first);
            }
          }
          if (projectsResponse['success'] == true) {
            final allProjects = (projectsResponse['projects'] as List)
                .map((p) => Project.fromJson(p))
                .toList();
            _featuredProjects = allProjects.take(3).toList();
          }
          _isInsightsLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isInsightsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LocalizationBloc, LocalizationState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return Scaffold(
          body: RefreshIndicator(
            onRefresh: () async {
              await _fetchInsights();
              await _fetchOnboardingStatus();
            },
            child: CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: (MediaQuery.sizeOf(context).height * 0.44).clamp(280.0, 480.0),
                  floating: false,
                  pinned: true,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.settings, color: Colors.white),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SettingsPage()),
                      ),
                    ),
                  ],
                  flexibleSpace: FlexibleSpaceBar(
                    centerTitle: true,
                    title: Text(
                      state.translate('dholera_platform'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 16,
                      ),
                    ),
                    background: _HeroSlider(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildWelcomeAndOnboardingCard(context),
                        const SizedBox(height: 18),
                        _buildTpQuickStrip(context),
                        const SizedBox(height: 22),
                        _buildTrustBanner(context, state),
                        const SizedBox(height: 20),
                        _buildLatestNewsBanner(context),
                        const SizedBox(height: 32),
                        _buildSectionTitle(
                          context,
                          state.translate('benefits_title'),
                        ),
                        const SizedBox(height: 16),
                        _buildFeatureCard(
                          context,
                          Icons.map,
                          state.translate('verified_maps'),
                          state.translate('strategic_loc_desc'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const TpMapsPage(),
                            ),
                          ),
                        ),
                        _buildFeatureCard(
                          context,
                          Icons.trending_up,
                          state.translate('realtime_updates'),
                          state.translate('featured_insights_desc'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProjectsPage(),
                            ),
                          ),
                        ),
                        _buildFeatureCard(
                          context,
                          Icons.calculate,
                          state.translate('fee_calculator'),
                          state.translate('compliance_verification'),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ClearanceEnginePage(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        _buildSectionTitle(context, 'Investment Resources'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.real_estate_agent,
                                'Plots for Sale',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const PlotsForSalePage(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.menu_book,
                                'Investment Guide',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const InvestmentGuidePage(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildFeatureCard(
                          context,
                          Icons.account_balance_wallet,
                          'Government Schemes',
                          'Explore Gujarat Government and Central Government subsidies for Dholera.',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const GovernmentSchemesPage(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),
                        _buildSectionTitle(context, 'Core Infrastructure'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.airplanemode_active,
                                'Airport',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AirportPage(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.construction,
                                'Trunk Infra',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const InfrastructurePage(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.location_city,
                                'Smart City Features',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SmartCityPage(),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildSmallCard(
                                context,
                                Icons.directions_car,
                                'Travel & Lifestyle',
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const TravelLifestylePage(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 32),
                        _buildSectionTitle(context, 'Official Directories'),
                        const SizedBox(height: 16),
                        _buildFeatureCard(
                          context,
                          Icons.account_balance,
                          'Government Portals',
                          'Direct access to DSIRDA, RERA, and Land Records.',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const PortalsPage(),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: _buildSectionTitle(
                                context,
                                state.translate('featured_insights'),
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const UpdatesPage(),
                                ),
                              ),
                              child: const Text('SEE ALL'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (_isInsightsLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (_latestInsights.isEmpty)
                          const Text('No recent updates available.')
                        else
                          ..._latestInsights.map(
                            (u) => _buildInsightCard(context, u),
                          ),
                        const SizedBox(height: 40),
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
                                child: const Text(
                                  'Privacy Policy',
                                  style: TextStyle(
                                    color: Colors.grey,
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
                                child: const Text(
                                  'Terms of Service',
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 40),

                        _buildSectionTitle(context, 'Featured Developments'),
                        const SizedBox(height: 16),
                        if (_isInsightsLoading)
                          const Center(child: CircularProgressIndicator())
                        else if (_featuredProjects.isEmpty)
                          const Text('No projects available.')
                        else
                          _buildFeaturedProjects(context, state),

                        const SizedBox(height: 40),
                        _buildSiteVisitForm(context, state),
                        const SizedBox(height: 40),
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : Colors.white,
        borderRadius: BorderRadius.circular(22),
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
                backgroundColor: const Color(0xFFFF7A00).withValues(alpha: 0.14),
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
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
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

  Widget _buildTpQuickStrip(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final items = [
      ('TP 1–6 Maps', Icons.map_rounded, const TpMapsPage()),
      ('Clearance Fee', Icons.calculate_rounded, const ClearanceEnginePage()),
      ('Verified Plots', Icons.landscape_rounded, const PlotsForSalePage()),
      ('Projects', Icons.apartment_rounded, const ProjectsPage()),
    ];
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => item.$3),
            ),
            child: Container(
              width: 120,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$2, color: const Color(0xFFFF7A00), size: 22),
                  const SizedBox(height: 6),
                  Text(
                    item.$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.bold,
        color: Theme.of(context).primaryColor,
      ),
    );
  }

  Widget _buildFeatureCard(
    BuildContext context,
    IconData icon,
    String title,
    String desc, {
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        margin: const EdgeInsets.only(bottom: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: Theme.of(context).primaryColor),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      desc,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSmallCard(
    BuildContext context,
    IconData icon,
    String title, {
    VoidCallback? onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C2541) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF3A506B) : Colors.grey[200]!,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.orange, size: 26),
            const SizedBox(height: 10),
            Text(
              title.toUpperCase(),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInsightCard(BuildContext context, AppUpdate update) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UpdateDetailPage(update: update, isAdmin: false),
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1C2541) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? const Color(0xFF3A506B) : Colors.grey[100]!,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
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
              padding: const EdgeInsets.all(20),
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
                          color: Colors.blue[50],
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          update.category.toUpperCase(),
                          style: const TextStyle(
                            color: Colors.blue,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Text(
                        DateFormat('MMM dd').format(update.createdAt),
                        style: TextStyle(color: Colors.grey[400], fontSize: 10),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    update.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    update.content.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 13,
                      height: 1.5,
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

  Widget _buildTrustBanner(BuildContext context, LocalizationState state) {
    final logos = [
      'assets/images/tata.png',
      'assets/images/larsen-toubro.png',
      'assets/images/torrent.png',
      'assets/images/renew.png',
      'assets/images/vedanta.png',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          state.translate('institutional_anchors_title').toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(height: 60, child: _AutoScrollingLogos(logos: logos)),
      ],
    );
  }

  Widget _buildLatestNewsBanner(BuildContext context) {
    final update = _latestInsights.isNotEmpty ? _latestInsights.first : null;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AppExclusiveNewsPage()),
      ),
      child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B1020), Color(0xFF172554)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'LATEST NEWS',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
              if (update?.isExclusive == true) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'APP ONLY',
                    style: TextStyle(
                      color: Colors.amber,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.1,
                    ),
                  ),
                ),
              ],
              const Spacer(),
              Icon(
                Icons.notifications_active_outlined,
                color: Colors.orange.shade200,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            update?.title ?? 'No admin news posted yet',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            update == null
                ? 'When the admin publishes a blog or update, it will appear here first and then on the Updates screen.'
                : update.content
                    .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
                    .trim(),
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 14,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              if (update != null)
                Text(
                  DateFormat('dd MMM yyyy').format(update.createdAt),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                )
              else
                Text(
                  'Admin to user news feed',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const Spacer(),
              const Icon(Icons.arrow_forward_rounded, color: Colors.orangeAccent),
            ],
          ),
        ],
      ),
    ));
  }

  Widget _buildFeaturedProjects(BuildContext context, LocalizationState state) {
    return SizedBox(
      height: 280,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _featuredProjects.length,
        separatorBuilder: (_, __) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
          final project = _featuredProjects[index];
          return GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProjectDetailPage(project: project),
              ),
            ),
            child: Container(
              width: 260,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                    child: Image.network(
                      (project.image ?? '').startsWith('http')
                          ? (project.image ?? '')
                          : 'https://api.dholeraplatform.com${project.image ?? ''}',
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Image.asset(
                        'assets/images/ui_blueprint.png',
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            project.category.toUpperCase(),
                            style: const TextStyle(
                              color: Colors.orange,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          project.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              size: 12,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                project.location ?? 'Dholera SIR',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSiteVisitForm(BuildContext context, LocalizationState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF0B132B),
        borderRadius: BorderRadius.circular(24),
      ),
      child: _isSubmitSuccess
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: Colors.greenAccent,
                    size: 64,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.translate('request_received'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'We will contact you shortly.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => setState(() {
                      _isSubmitSuccess = false;
                      _name = '';
                      _phone = '';
                      _visitDate = null;
                    }),
                    child: const Text(
                      'BOOK ANOTHER',
                      style: TextStyle(color: Colors.orange),
                    ),
                  ),
                ],
              ),
            )
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.orange.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      state.translate('exclusive_offer'),
                      style: const TextStyle(
                        color: Colors.orange,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    state.translate('talk_to_owner_title').toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Form Fields
                  TextFormField(
                    initialValue: _name,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: state.translate('full_name'),
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    validator: (val) =>
                        val == null || val.isEmpty ? 'Required' : null,
                    onSaved: (val) => _name = val ?? '',
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    initialValue: _phone,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white),
                    maxLength: 10,
                    decoration: InputDecoration(
                      labelText: state.translate('mobile_number'),
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      counterText: '',
                    ),
                    validator: (val) => val == null || val.length != 10
                        ? 'Enter 10 digit number'
                        : null,
                    onSaved: (val) => _phone = val ?? '',
                  ),
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now().add(
                          const Duration(days: 1),
                        ),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 7)),
                      );
                      if (date != null) setState(() => _visitDate = date);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _visitDate == null
                                ? state.translate('deployment_date')
                                : DateFormat(
                                    'MMM dd, yyyy',
                                  ).format(_visitDate!),
                            style: TextStyle(
                              color: _visitDate == null
                                  ? Colors.grey
                                  : Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          const Icon(
                            Icons.calendar_today,
                            color: Colors.grey,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_visitDate == null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8, left: 12),
                      child: Text(
                        state.translate('date_limit_msg'),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () async {
                              if (_formKey.currentState!.validate() &&
                                  _visitDate != null) {
                                final messenger = ScaffoldMessenger.of(context);
                                _formKey.currentState!.save();
                                setState(() => _isSubmitting = true);
                                try {
                                  await _apiService.createLead({
                                    'name': _name,
                                    'phone': _phone,
                                    'date': _visitDate!.toIso8601String(),
                                    'source': 'App Site Visit Request',
                                    'notes':
                                        'Requested site visit for: ${_visitDate!.toIso8601String()}',
                                  });
                                  await _apiService.trackActivity(
                                    'Lead Submitted',
                                  );
                                  if (mounted) {
                                    setState(() => _isSubmitSuccess = true);
                                  }
                                } catch (e) {
                                  messenger.showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Saved locally, but failed to sync to server',
                                      ),
                                    ),
                                  );
                                } finally {
                                  if (mounted) {
                                    setState(() => _isSubmitting = false);
                                  }

                                  // Always try to open WhatsApp as a fallback/notification
                                  final msg = """Hello Naresh, I have submitted a Site Visit Request.
*Name:* $_name
*Phone:* $_phone
*Date:* ${DateFormat('MMM dd, yyyy').format(_visitDate!)}""";
                                  final uri = Uri.parse(
                                    "https://wa.me/918200448270?text=${Uri.encodeComponent(msg)}",
                                  );
                                  if (await canLaunchUrl(uri)) {
                                    await launchUrl(
                                      uri,
                                      mode: LaunchMode.externalApplication,
                                    );
                                  }
                                }
                              } else if (_visitDate == null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please select a preferred date',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              state.translate('establish_conn').toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _AutoScrollingLogos extends StatefulWidget {
  final List<String> logos;
  const _AutoScrollingLogos({required this.logos});

  @override
  State<_AutoScrollingLogos> createState() => _AutoScrollingLogosState();
}

class _AutoScrollingLogosState extends State<_AutoScrollingLogos> {
  final ScrollController _scrollController = ScrollController();
  Timer? _scrollTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startScrolling();
    });
  }

  void _startScrolling() {
    if (_scrollTimer != null || !mounted) return;
    _scrollTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || !_scrollController.hasClients) return;
      final double maxScroll = _scrollController.position.maxScrollExtent;
      final double currentScroll = _scrollController.position.pixels;

      if (currentScroll >= maxScroll - 50) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.jumpTo(currentScroll + 1.0);
      }
    });
  }

  @override
  void dispose() {
    _scrollTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: _scrollController,
      scrollDirection: Axis.horizontal,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(right: 32),
          child: Opacity(
            opacity: 0.7,
            child: Image.asset(
              widget.logos[index % widget.logos.length],
              height: 40,
              width: 80,
              fit: BoxFit.contain,
            ),
          ),
        );
      },
    );
  }
}

class _HeroSlider extends StatefulWidget {
  @override
  State<_HeroSlider> createState() => _HeroSliderState();
}

class _HeroSliderState extends State<_HeroSlider>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late AnimationController _animationController;
  Timer? _autoScrollTimer;
  int _currentPage = 0;
  final List<String> _images = [
    'assets/images/dholera_landscape_wide.png',
    'assets/images/futuristic_dholera.png',
    'assets/images/airportFeatureimage.webp',
    'assets/images/airportVision.webp',
    'assets/images/expressHighway.webp',
    'assets/images/bliss_grandeur.jpg',
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat(reverse: true);
    _startAutoScroll();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer(const Duration(seconds: 5), () {
      if (!mounted) return;
      final int nextPage = (_currentPage + 1) % _images.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 1200),
        curve: Curves.easeInOut,
      );
      _startAutoScroll();
    });
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _animationController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return Transform.scale(
              scale: 1.05 + (_animationController.value * 0.05),
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (idx) => setState(() => _currentPage = idx),
                itemCount: _images.length,
                itemBuilder: (context, index) {
                  return Image.asset(
                    _images[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: Colors.black87),
                  );
                },
              ),
            );
          },
        ),
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.6),
                Colors.black.withValues(alpha: 0.1),
                Colors.black.withValues(alpha: 0.4),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 20.0,
            ),
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'DHOLERA PLATFORM',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Dholera Platform is a comprehensive application designed for exploring and tracking real estate investments, smart city developments, and infrastructure progress in Dholera SIR.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        ElevatedButton.icon(
                          onPressed: () async {
                            final uri = Uri.parse(
                              "https://wa.me/918200448270?text=Hello%20Owner",
                            );
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(
                                uri,
                                mode: LaunchMode.externalApplication,
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.orange,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          icon: const Icon(Icons.chat),
                          label: const Text(
                            'Talk to Owner',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ProjectsPage(),
                            ),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(
                              color: Colors.white,
                              width: 2,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                          ),
                          icon: const Icon(Icons.business),
                          label: const Text(
                            'View Projects',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
