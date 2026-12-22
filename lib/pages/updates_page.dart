import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../apps/app_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../blocs/localization/localization_bloc.dart';
import '../config/app_target.dart';
import '../models/app_update.dart';
import '../services/api_service.dart';
import 'app_exclusive_news_page.dart';
import 'update_detail_page.dart';

class UpdatesPage extends StatefulWidget {
  const UpdatesPage({super.key});

  @override
  State<UpdatesPage> createState() => _UpdatesPageState();
}

class _UpdatesPageState extends State<UpdatesPage> {
  final ApiService _apiService = ApiService();
  List<AppUpdate> _updates = [];
  bool _isLoading = true;
  String? _error;

  bool get _canEditUpdates =>
      AppTargetConfig.isAdmin &&
      context.read<AuthBloc>().state.role == AppRole.adminOwner &&
      AppNavigation.blogEditorLauncher != null;

  @override
  void initState() {
    super.initState();
    _fetchUpdates();
  }

  Future<void> _fetchUpdates() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final lang = context.read<LocalizationBloc>().state.locale.languageCode;
      final isAdmin = AppTargetConfig.isAdmin &&
          context.read<AuthBloc>().state.role == AppRole.adminOwner;
      final response = await _apiService.getUpdates(
        lang: lang,
        audience: 'app',
        includeAll: isAdmin,
      );
      if (!mounted) return;
      if (response['success'] == true) {
        final List<dynamic> updatesData = response['updates'] ?? [];
        setState(() {
          _updates = AppUpdate.fromList(updatesData);
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load updates';
          _isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _navigateToEditor([AppUpdate? update]) async {
    final launcher = AppNavigation.blogEditorLauncher;
    if (launcher == null || !AppTargetConfig.isAdmin) return;
    final result = await launcher(context, update: update);
    if (result == true) {
      await _fetchUpdates();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _canEditUpdates;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(
          isAdmin ? 'AI BLOGS & UPDATES' : 'INTELLIGENCE',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 15,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
        actions: [
          if (!isAdmin)
            IconButton(
              tooltip: 'App-Exclusive News',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const AppExclusiveNewsPage(),
                ),
              ),
              icon: const Icon(Icons.bolt_rounded, color: Color(0xFFFF7A00)),
            ),
          IconButton(
            onPressed: _fetchUpdates,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : _error != null
              ? _buildErrorView()
              : _updates.isEmpty
                  ? _buildEmptyView()
                  : RefreshIndicator(
                      color: Colors.orange,
                      onRefresh: _fetchUpdates,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(24),
                        itemCount: _updates.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 24),
                        itemBuilder: (context, index) {
                          return _buildUpdateCard(
                            _updates[index],
                            isAdmin,
                            isDark,
                          );
                        },
                      ),
                    ),
      floatingActionButton: isAdmin
          ? FloatingActionButton(
              onPressed: _navigateToEditor,
              backgroundColor: Colors.amber,
              foregroundColor: const Color(0xFF0F172A),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildUpdateCard(AppUpdate update, bool isAdmin, bool isDark) {
    return GestureDetector(
      onTap: isAdmin
          ? () => _navigateToEditor(update)
          : () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      UpdateDetailPage(update: update, isAdmin: false),
                ),
              ),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0F172A) : Colors.white,
          borderRadius: BorderRadius.circular(32),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.blueGrey[100]!,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.4 : 0.05),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (update.resolvedImageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(32),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    update.resolvedImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        Container(color: Colors.blueGrey[100]),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        update.category.toUpperCase(),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: Colors.orange[700],
                          letterSpacing: 1.2,
                        ),
                      ),
                      if (update.isExclusive)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'APP ONLY',
                            style: TextStyle(
                              color: Colors.orange,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      if (isAdmin && !update.published)
                        Container(
                          margin: const EdgeInsets.only(left: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'DRAFT',
                            style: TextStyle(
                              color: Colors.blue,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      const Spacer(),
                      Text(
                        DateFormat('MMM d, yyyy').format(update.createdAt),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          color: Colors.grey[500],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    update.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    update.content.replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' '),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      height: 1.5,
                      color: Colors.grey[600],
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _navigateToEditor(update),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          update.published ? 'EDIT BLOG' : 'EDIT DRAFT',
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.orange[800],
                          side: BorderSide(color: Colors.orange[300]!),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: Colors.orange),
            const SizedBox(height: 16),
            const Text(
              'Content Temporarily Unavailable',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'We are currently performing maintenance or experiencing high traffic. Please check back later.',
              style: TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchUpdates,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('RETRY'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.feed_outlined, size: 64, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            'NO INTELLIGENCE FOUND',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.w900,
              color: Colors.grey[400],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _fetchUpdates,
            child: const Text('REFRESH'),
          ),
        ],
      ),
    );
  }
}
