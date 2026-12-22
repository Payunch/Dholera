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
  final TextEditingController _searchController = TextEditingController();
  List<AppUpdate> _updates = [];
  bool _isLoading = true;
  bool _showSearch = false;
  String _selectedCategory = 'All';
  String _searchQuery = '';
  String? _error;

  static const List<String> _categories = [
    'All',
    'Infrastructure',
    'Industrial',
    'Investment',
    'News',
  ];

  bool get _canEditUpdates =>
      AppTargetConfig.isAdmin &&
      context.read<AuthBloc>().state.role == AppRole.adminOwner &&
      AppNavigation.blogEditorLauncher != null;

  @override
  void initState() {
    super.initState();
    _fetchUpdates();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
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
          _error = response['error']?.toString() ?? 'Failed to load updates';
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

  List<AppUpdate> get _filteredUpdates {
    return _updates.where((u) {
      final matchesCategory = _selectedCategory == 'All' ||
          u.category.toLowerCase() == _selectedCategory.toLowerCase();
      if (!matchesCategory) return false;
      if (_searchQuery.trim().isEmpty) return true;
      final q = _searchQuery.trim().toLowerCase();
      return u.title.toLowerCase().contains(q) ||
          u.category.toLowerCase().contains(q) ||
          u.content.toLowerCase().contains(q);
    }).toList();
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
    final filtered = _filteredUpdates;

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
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
        actions: [
          IconButton(
            tooltip: _showSearch ? 'Close Search' : 'Search Updates',
            onPressed: () {
              setState(() {
                _showSearch = !_showSearch;
                if (!_showSearch) {
                  _searchController.clear();
                  _searchQuery = '';
                }
              });
            },
            icon: Icon(_showSearch ? Icons.close_rounded : Icons.search_rounded),
          ),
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
            tooltip: 'Refresh',
            onPressed: _fetchUpdates,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_showSearch)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v),
                style: TextStyle(
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Search Dholera intelligence...',
                  hintStyle: TextStyle(
                    color: isDark ? Colors.grey[400] : Colors.grey[500],
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFFFF7A00),
                  ),
                  filled: true,
                  fillColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          if (!_isLoading && _error == null && _updates.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              child: Row(
                children: [
                  for (int index = 0; index < _categories.length; index++) ...[
                    if (index > 0) const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text(_categories[index]),
                      selected: _selectedCategory == _categories[index],
                      onSelected: (_) =>
                          setState(() => _selectedCategory = _categories[index]),
                      selectedColor: const Color(0xFFFF7A00),
                      backgroundColor:
                          isDark ? const Color(0xFF0F172A) : Colors.white,
                      labelStyle: TextStyle(
                        color: _selectedCategory == _categories[index]
                            ? Colors.white
                            : (isDark
                                ? Colors.grey[300]
                                : const Color(0xFF0F172A)),
                        fontWeight: _selectedCategory == _categories[index]
                            ? FontWeight.w800
                            : FontWeight.w600,
                        fontSize: 12,
                      ),
                      side: BorderSide(
                        color: _selectedCategory == _categories[index]
                            ? const Color(0xFFFF7A00)
                            : (isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFE2E8F0)),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: Color(0xFFFF7A00)),
                  )
                : _error != null
                    ? _buildErrorView(isDark)
                    : filtered.isEmpty
                        ? _buildEmptyView(isDark)
                        : RefreshIndicator(
                            color: const Color(0xFFFF7A00),
                            onRefresh: _fetchUpdates,
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                return _buildUpdateCard(
                                  filtered[index],
                                  isAdmin,
                                  isDark,
                                );
                              },
                            ),
                          ),
          ),
        ],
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
    return InkWell(
      borderRadius: BorderRadius.circular(22),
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
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isDark
                ? const Color(0xFF1E293B)
                : const Color(0xFFE2E8F0),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (update.resolvedImageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.network(
                    update.resolvedImageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                      child: Center(
                        child: Icon(
                          Icons.article_outlined,
                          size: 40,
                          color: isDark ? Colors.white30 : Colors.grey[400],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              update.category.toUpperCase(),
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                color: const Color(0xFFFF7A00),
                                letterSpacing: 1.0,
                              ),
                            ),
                            if (update.isExclusive)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.orange.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'APP ONLY',
                                  style: TextStyle(
                                    color: Color(0xFFFF7A00),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                            if (isAdmin && !update.published)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'DRAFT',
                                  style: TextStyle(
                                    color: Colors.blue,
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        DateFormat('MMM d, yyyy').format(update.createdAt),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: isDark ? Colors.grey[400] : Colors.grey[500],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    update.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      height: 1.25,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    update.content
                        .replaceAll(RegExp(r'<[^>]*>|&[^;]+;'), ' ')
                        .trim(),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 13.5,
                      height: 1.5,
                      color: isDark ? Colors.grey[300] : Colors.grey[600],
                    ),
                  ),
                  if (isAdmin) ...[
                    const SizedBox(height: 16),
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

  Widget _buildErrorView(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: Color(0xFFFF7A00)),
            const SizedBox(height: 16),
            Text(
              'Content Temporarily Unavailable',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : const Color(0xFF0F172A),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'We are currently refreshing our intelligence feed. Please try again.',
              style: TextStyle(
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _fetchUpdates,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF7A00),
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

  Widget _buildEmptyView(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.feed_outlined,
              size: 64,
              color: isDark ? Colors.white24 : Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'NO INTELLIGENCE FOUND',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w900,
                color: isDark ? Colors.grey[400] : Colors.grey[500],
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                if (_selectedCategory != 'All' || _searchQuery.isNotEmpty) {
                  setState(() {
                    _selectedCategory = 'All';
                    _searchQuery = '';
                    _searchController.clear();
                  });
                } else {
                  _fetchUpdates();
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF7A00),
                foregroundColor: Colors.white,
              ),
              child: Text(
                (_selectedCategory != 'All' || _searchQuery.isNotEmpty)
                    ? 'CLEAR FILTERS'
                    : 'REFRESH',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
