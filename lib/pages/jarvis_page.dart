import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';
import 'system_page.dart';

class JarvisPage extends StatefulWidget {
  const JarvisPage({super.key});

  @override
  State<JarvisPage> createState() => _JarvisPageState();
}

class _JarvisPageState extends State<JarvisPage> {
  final ApiService _apiService = ApiService();
  Map<String, dynamic>? _serverHealth;
  bool _loadingHealth = false;
  List<Map<String, dynamic>> _jarvisMessages = [];
  bool _loadingMessages = false;
  String _selectedCategory = 'all';
  final Set<String> _collapsedDays = {};

  @override
  void initState() {
    super.initState();
    unawaited(_refreshJarvis());
  }

  Future<void> _refreshJarvis() async {
    await Future.wait([
      _loadServerHealth(),
      _loadJarvisMessages(),
    ]);
  }

  Future<void> _loadServerHealth() async {
    if (mounted) setState(() => _loadingHealth = true);
    try {
      final headers = await _apiService.getMutationHeaders();
      final url = Uri.parse('${_apiService.apiBaseUrl}/bi/server-health');
      final response = await _apiService.apiClient.get(url, headers: headers);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (mounted && decoded is Map<String, dynamic>) {
          setState(
            () => _serverHealth =
                decoded['server'] as Map<String, dynamic>? ?? decoded,
          );
        }
      }
    } catch (_) {
      // Preserve last known health snapshot
    } finally {
      if (mounted) setState(() => _loadingHealth = false);
    }
  }

  Future<void> _loadJarvisMessages() async {
    if (mounted) setState(() => _loadingMessages = true);
    try {
      final headers = await _apiService.getMutationHeaders();
      final url =
          Uri.parse('${_apiService.apiBaseUrl}/bi/jarvis-messages?limit=80');
      final response = await _apiService.apiClient.get(url, headers: headers);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (mounted && decoded is Map<String, dynamic>) {
          final raw = decoded['messages'] as List<dynamic>? ?? [];
          setState(() {
            _jarvisMessages = raw
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList();
          });
        }
      }
    } catch (_) {
      // Preserve last known messages
    } finally {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  DateTime? _parseTimestamp(dynamic raw) {
    if (raw == null) return null;
    final parsed = DateTime.tryParse(raw.toString());
    return parsed?.toLocal();
  }

  String _dayKey(DateTime? dt) {
    if (dt == null) return 'unknown';
    return DateFormat('yyyy-MM-dd').format(dt);
  }

  String _dayLabel(String dayKey) {
    if (dayKey == 'unknown') return 'Earlier';
    final dt = DateTime.tryParse(dayKey);
    if (dt == null) return dayKey;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final target = DateTime(dt.year, dt.month, dt.day);
    if (target == today) return 'Today • ${DateFormat('dd MMM').format(dt)}';
    if (target == yesterday) {
      return 'Yesterday • ${DateFormat('dd MMM').format(dt)}';
    }
    return DateFormat('EEE, dd MMM yyyy').format(dt);
  }

  bool _matchesCategory(Map<String, dynamic> msg) {
    if (_selectedCategory == 'all') return true;
    final cat = (msg['category'] ?? 'info').toString().toLowerCase();
    if (_selectedCategory == 'alert') {
      return cat == 'alert' || cat == 'web_alert';
    }
    return cat == _selectedCategory;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _jarvisMessages.where(_matchesCategory).toList();

    // Group messages day-wise (preserving newest-first order)
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final msg in filtered) {
      final dt = _parseTimestamp(msg['timestamp'] ?? msg['createdAt']);
      final key = _dayKey(dt);
      grouped.putIfAbsent(key, () => []).add(msg);
    }
    final dayKeys = grouped.keys.toList()
      ..sort((a, b) {
        if (a == 'unknown') return 1;
        if (b == 'unknown') return -1;
        return b.compareTo(a);
      });

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Jarvis Intelligence',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        actions: [
          IconButton(
            tooltip: 'Refresh Jarvis',
            onPressed: _refreshJarvis,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'System Management',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SystemPage()),
            ),
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshJarvis,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            _buildServerHealthCard(),
            const SizedBox(height: 18),
            _buildCategoryFilters(),
            const SizedBox(height: 18),
            if (_loadingMessages && _jarvisMessages.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
              )
            else if (dayKeys.isEmpty)
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                elevation: 0,
                child: const Padding(
                  padding: EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.smart_toy_outlined, color: Colors.grey),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'No Jarvis messages found for this filter. Pull down to refresh.',
                          style: TextStyle(color: Colors.grey, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...dayKeys.map((key) {
                final items = grouped[key]!;
                final isCollapsed = _collapsedDays.contains(key);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        setState(() {
                          if (isCollapsed) {
                            _collapsedDays.remove(key);
                          } else {
                            _collapsedDays.add(key);
                          }
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 4,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isCollapsed
                                  ? Icons.keyboard_arrow_right_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: Colors.teal,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _dayLabel(key).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w900,
                                color: Colors.teal,
                                letterSpacing: 1.1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.teal.withAlpha(22),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${items.length}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.teal,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!isCollapsed) ...items.map(_buildMessageCard),
                    const SizedBox(height: 10),
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildServerHealthCard() {
    final status = _serverHealth?['status']?.toString() ??
        (_loadingHealth ? 'checking...' : 'unavailable');
    final disk = _serverHealth?['disk_percent']?.toString() ?? '--';
    final ram = _serverHealth?['ram_percent']?.toString() ?? '--';
    final isOk = status == 'ok';
    final color = isOk ? Colors.teal : Colors.amber;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      child: InkWell(
        onTap: _refreshJarvis,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withAlpha(22),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isOk ? Icons.verified_user : Icons.monitor_heart,
                  color: color,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jarvis OCI Watchdog (${status.toUpperCase()})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Disk: $disk% | RAM: $ram% • Tap to refresh',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.refresh, color: Colors.grey, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryFilters() {
    const chips = [
      ('all', 'All'),
      ('report', 'Reports'),
      ('alert', 'Alerts'),
      ('auto_heal', 'Auto-Heal'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: chips.map((entry) {
          final value = entry.$1;
          final label = entry.$2;
          final selected = _selectedCategory == value;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(label),
              selected: selected,
              selectedColor: Colors.teal.withAlpha(32),
              labelStyle: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: selected ? Colors.teal : Colors.grey[700],
              ),
              onSelected: (_) => setState(() => _selectedCategory = value),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildMessageCard(Map<String, dynamic> msg) {
    final category = (msg['category'] ?? 'info').toString();
    final title = (msg['title'] ?? 'Jarvis Update').toString();
    final body = (msg['message'] ?? '').toString();
    final dt = _parseTimestamp(msg['timestamp'] ?? msg['createdAt']);
    final timeStr = dt != null
        ? DateFormat('hh:mm a').format(dt)
        : (msg['timestamp'] ?? '').toString();

    Color badgeColor = Colors.indigo;
    IconData icon = Icons.info_outline;
    if (category == 'report') {
      badgeColor = Colors.teal;
      icon = Icons.summarize_outlined;
    } else if (category == 'auto_heal') {
      badgeColor = Colors.green;
      icon = Icons.build_circle_outlined;
    } else if (category == 'alert' || category == 'web_alert') {
      badgeColor = Colors.deepOrange;
      icon = Icons.warning_amber_rounded;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: badgeColor, size: 19),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: badgeColor.withAlpha(24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    category.toUpperCase(),
                    style: TextStyle(
                      color: badgeColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            if (timeStr.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                timeStr,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ],
            if (body.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                body,
                style: const TextStyle(fontSize: 13, height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
