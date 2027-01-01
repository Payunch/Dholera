import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../apps/app_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/leads/leads_bloc.dart';
import '../blocs/leads/leads_event.dart';
import '../blocs/localization/localization_bloc.dart';
import '../config/assets.dart';
import '../models/app_update.dart';
import '../models/lead.dart';
import '../services/api_service.dart';
import '../services/app_update_service.dart';
import '../services/notification_service.dart';
import '../theme/app_colors.dart';
import 'admin/project_manager_page.dart';
import 'admin/tp_map_manager_page.dart';
import 'analytics_overview_page.dart';
import 'approvals_page.dart';
import 'database_explorer_page.dart';
import 'leads_page.dart';
import 'pdf_manager_page.dart';
import 'system_page.dart';
import 'jarvis_page.dart';
import 'updates_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  StreamSubscription? _notificationSubscription;
  late ApiService _apiService;
  Map<String, dynamic>? _analytics;
  bool _isLoadingAnalytics = false;
  List<AppUpdate> _latestUpdates = [];
  bool _isLoadingUpdates = false;
  DateTimeRange? _selectedDateRange;

  int _pendingApprovalsCount = 0;
  Timer? _notificationTimer;

  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _setupNotificationListener();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _initDashboard();
        AppUpdateService().checkForUpdates(context, silent: true);
      }
    });
  }

  Future<void> _initDashboard() async {
    await _loadAnalytics();
    await _loadLatestUpdates();
    await _startNotificationPolling();
  }

  void _setupNotificationListener() {
    _notificationSubscription = NotificationService.dataStream.listen((data) {
      if (!mounted) return;
      final notificationType = data['type']?.toString();
      if (notificationType == 'insight') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'New update published: ${data['title'] ?? 'Latest insight'}',
            ),
            backgroundColor: Colors.amber.shade800,
            action: SnackBarAction(
              label: 'OPEN',
              textColor: Colors.white,
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UpdatesPage()),
              ),
            ),
          ),
        );
        _loadLatestUpdates();
        return;
      }

      if (notificationType != null &&
          !notificationType.startsWith('lead') &&
          data['lead_id'] == null) {
        return;
      }

      final lead = Lead(
        id: int.tryParse(data['lead_id']?.toString() ?? '0') ?? 0,
        name: data['name'] ?? 'New Lead',
        phone: data['phone'] ?? '',
        source: data['source'] ?? 'Push',
        timeSpent: 0,
        status: 'New',
        verified: true,
        returningVisitor: false,
        visitCount: 1,
        isRegistered: false,
        isRead: false,
        createdAt:
            DateTime.tryParse(data['createdAt'] ?? '') ?? DateTime.now(),
      );
      context.read<LeadsBloc>().add(LeadAddedManually(lead));
    });
  }

  @override
  void dispose() {
    _notificationSubscription?.cancel();
    _notificationTimer?.cancel();
    super.dispose();
  }

  Future<void> _startNotificationPolling() async {
    await _checkPendingApprovals();
    _notificationTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      _checkPendingApprovals();
    });
  }

  Future<void> _checkPendingApprovals() async {
    try {
      final result = await _apiService.getPendingCount();
      if (result['success'] == true) {
        final newCount = result['count'] ?? 0;
        if (!mounted) return;

        if (newCount > _pendingApprovalsCount) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'NEW PAYMENT: A user is awaiting approval.',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              backgroundColor: const Color(0xFF0F172A),
              duration: const Duration(seconds: 10),
              action: SnackBarAction(
                label: 'VIEW',
                textColor: Colors.amber,
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ApprovalsPage()),
                ),
              ),
            ),
          );
        }

        if (mounted) {
          setState(() => _pendingApprovalsCount = newCount);
        }
      }
    } catch (_) {}
  }

  Future<void> _loadAnalytics() async {
    if (!mounted) return;
    setState(() => _isLoadingAnalytics = true);
    try {
      final result = _selectedDateRange == null
          ? await _apiService.getAnalytics()
          : await _apiService.getDetailedAnalytics(
              _selectedDateRange!.start,
              _selectedDateRange!.end,
            );

      if (mounted && result['success'] == true) {
        setState(() => _analytics = result['analytics']);
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoadingAnalytics = false);
      }
    }
  }

  Future<void> _loadLatestUpdates() async {
    if (!mounted) return;
    setState(() => _isLoadingUpdates = true);
    try {
      final lang = context.read<LocalizationBloc>().state.locale.languageCode;
      final result = await _apiService.getUpdates(lang: lang, includeAll: true);
      if (mounted && result['success'] == true) {
        setState(() {
          _latestUpdates = AppUpdate.fromList(
            (result['updates'] ?? []) as List<dynamic>,
          ).take(3).toList();
        });
      }
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _isLoadingUpdates = false);
      }
    }
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 1)),
      initialDateRange: _selectedDateRange,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: Colors.amber,
              onPrimary: Color(0xFF0F172A),
              surface: Color(0xFF0F172A),
              onSurface: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDateRange = picked);
      await _loadAnalytics();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary = isDark ? Colors.grey[400]! : AppColors.textSecondary;
    final surfaceColor = isDark ? const Color(0xFF0F172A) : AppColors.surface;
    final borderColor = isDark ? const Color(0xFF1E293B) : AppColors.border;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : AppColors.background,
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset(AppAssets.logoPath, height: 30, fit: BoxFit.contain),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Operations Console',
                  style: TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: -0.3,
                  ),
                ),
                const Text(
                  'EXECUTIVE CONTROL',
                  style: TextStyle(
                    color: Colors.amber,
                    fontWeight: FontWeight.w800,
                    fontSize: 9,
                    letterSpacing: 1.4,
                  ),
                ),
              ],
            ),
          ],
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month, color: Colors.amber),
            onPressed: _selectDateRange,
            tooltip: 'Filter by Date',
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_outlined,
                  color: Colors.amber,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ApprovalsPage()),
                ),
              ),
              if (_pendingApprovalsCount > 0)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 14,
                      minHeight: 14,
                    ),
                    child: Text(
                      '$_pendingApprovalsCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              final adminLabel = authState.userEmail?.isNotEmpty == true
                  ? authState.userEmail!
                  : (authState.userName ?? 'Admin');
              return PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: Colors.amber),
                onSelected: (value) {
                  if (value == 'logout') {
                    context.read<AuthBloc>().add(AuthLogoutRequested());
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (!mounted) return;
                      AppNavigation.resetToAuth(context);
                    });
                  }
                },
                itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                  PopupMenuItem<String>(
                    value: 'profile',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.admin_panel_settings,
                          color: Colors.amber,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            adminLabel,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const PopupMenuDivider(),
                  const PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: [
                        Icon(Icons.logout, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Sign Out', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
      body: _isLoadingAnalytics
          ? const Center(child: CircularProgressIndicator(color: Colors.amber))
          : RefreshIndicator(
              color: Colors.amber,
              onRefresh: () async {
                await _loadAnalytics();
                await _loadLatestUpdates();
                await _checkPendingApprovals();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _selectedDateRange == null
                              ? 'Overview'
                              : '${DateFormat('MMM d').format(_selectedDateRange!.start)} - ${DateFormat('MMM d').format(_selectedDateRange!.end)}',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        if (_selectedDateRange != null)
                          TextButton(
                            onPressed: () {
                              setState(() => _selectedDateRange = null);
                              _loadAnalytics();
                            },
                            child: const Text(
                              'Reset',
                              style: TextStyle(color: Colors.amber),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (_analytics != null)
                      GridView.count(
                        crossAxisCount: 2,
                        crossAxisSpacing: 16,
                        mainAxisSpacing: 16,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        childAspectRatio: 1.2,
                        children: [
                          _buildStatCard(
                            'Total Leads',
                            _analytics?['totalLeads']?.toString() ?? '0',
                            Colors.amber,
                            Icons.people,
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            hasNew: (_analytics?['leadsToday'] ?? 0) > 0,
                          ),
                          _buildStatCard(
                            'Approvals',
                            _pendingApprovalsCount.toString(),
                            Colors.orange,
                            Icons.check_circle,
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                            hasNew: _pendingApprovalsCount > 0,
                          ),
                          _buildStatCard(
                            'This Month',
                            _analytics?['leadsThisMonth']?.toString() ?? '0',
                            AppColors.accentSuccess,
                            Icons.trending_up,
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                          ),
                          _buildStatCard(
                            'Visitors',
                            _analytics?['totalVisitors']?.toString() ?? '0',
                            Colors.lightBlueAccent,
                            Icons.visibility,
                            surfaceColor: surfaceColor,
                            borderColor: borderColor,
                            textPrimary: textPrimary,
                            textSecondary: textSecondary,
                          ),
                        ],
                      ),
                    const SizedBox(height: 32),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Latest Updates',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: _loadLatestUpdates,
                          child: const Text(
                            'Refresh',
                            style: TextStyle(color: Colors.amber),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_isLoadingUpdates)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: CircularProgressIndicator(
                            color: Colors.amber,
                          ),
                        ),
                      )
                    else if (_latestUpdates.isEmpty)
                      Text(
                        'No published updates yet.',
                        style: TextStyle(
                          color: textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    else
                      Column(
                        children: _latestUpdates.map((update) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: InkWell(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const UpdatesPage(),
                                ),
                              ),
                              borderRadius: BorderRadius.circular(18),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: surfaceColor,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: Colors.amber.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: const Icon(
                                        Icons.article_outlined,
                                        color: Colors.amber,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            update.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                              color: textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            update.category,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right,
                                      color: textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 24),
                    Text(
                      'Management',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildActionGrid(),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    Color color,
    IconData icon, {
    required Color surfaceColor,
    required Color borderColor,
    required Color textPrimary,
    required Color textSecondary,
    bool hasNew = false,
  }) {
    return InkWell(
      onTap: title == 'Approvals'
          ? () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ApprovalsPage()),
              )
          : null,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha(10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(icon, color: color, size: 24),
                    const Spacer(),
                    Text(
                      value,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    color: textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (hasNew)
              Positioned(
                top: 0,
                right: 0,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionGrid() {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.1,
      children: [
        _buildActionTile(
          'Approvals',
          Icons.fact_check,
          Colors.amber,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ApprovalsPage()),
          ),
        ),
        _buildActionTile(
          'Analytics',
          Icons.analytics,
          Colors.orange,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AnalyticsOverviewPage()),
          ),
        ),
        _buildActionTile(
          'Leads CRM',
          Icons.people,
          Colors.lightBlueAccent,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const LeadsPage()),
          ),
        ),
        _buildActionTile(
          'Updates',
          Icons.edit_document,
          AppColors.accentWarning,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const UpdatesPage()),
          ),
        ),
        _buildActionTile(
          'Projects',
          Icons.business_center,
          Colors.deepOrange,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProjectManagerPage()),
          ),
        ),
        _buildActionTile(
          'TP Maps',
          Icons.map_outlined,
          Colors.tealAccent,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TpMapManagerPage()),
          ),
        ),
        _buildActionTile(
          'Documents',
          Icons.picture_as_pdf,
          AppColors.accentSuccess,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PdfManagerPage()),
          ),
        ),
        _buildActionTile(
          'Database',
          Icons.storage,
          Colors.indigoAccent,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DatabaseExplorerPage()),
          ),
        ),
        _buildActionTile(
          'Jarvis',
          Icons.smart_toy,
          Colors.teal,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const JarvisPage()),
          ),
        ),
        _buildActionTile(
          'System',
          Icons.tune_rounded,
          Colors.blueGrey,
          () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const SystemPage()),
          ),
        ),
      ],
    );
  }

  Widget _buildActionTile(
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withAlpha(18),
          border: Border.all(color: color.withAlpha(45)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withAlpha(30),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
