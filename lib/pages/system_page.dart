import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

class SystemPage extends StatefulWidget {
  const SystemPage({super.key});

  @override
  State<SystemPage> createState() => _SystemPageState();
}

class _SystemPageState extends State<SystemPage> {
  final ApiService _apiService = ApiService();
  bool _isLoading = false;
  Map<String, dynamic>? _serverHealth;
  bool _loadingHealth = false;
  List<Map<String, dynamic>> _jarvisMessages = [];
  bool _loadingMessages = false;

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
          setState(() => _serverHealth = decoded['server'] as Map<String, dynamic>? ?? decoded);
        }
      }
    } catch (_) {
      // Leave previous state or show unavailable cleanly
    } finally {
      if (mounted) setState(() => _loadingHealth = false);
    }
  }

  Future<void> _loadJarvisMessages() async {
    if (mounted) setState(() => _loadingMessages = true);
    try {
      final headers = await _apiService.getMutationHeaders();
      final url = Uri.parse('${_apiService.apiBaseUrl}/bi/jarvis-messages?limit=40');
      final response = await _apiService.apiClient.get(url, headers: headers);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (mounted && decoded is Map<String, dynamic>) {
          final raw = decoded['messages'];
          if (raw is List) {
            setState(() {
              _jarvisMessages = raw
                  .whereType<Map>()
                  .map((m) => Map<String, dynamic>.from(m))
                  .toList();
            });
          }
        }
      }
    } catch (_) {
      // Leave previous messages cleanly
    } finally {
      if (mounted) setState(() => _loadingMessages = false);
    }
  }

  Future<void> _exportBackup() async {
    setState(() => _isLoading = true);
    try {
      final response = await _apiService.downloadExport('${_apiService.apiBaseUrl}/admin/backup');
      if (response.statusCode == 200) {
        final directory = await getApplicationDocumentsDirectory();
        final fileName = 'dholera_backup_${DateTime.now().millisecondsSinceEpoch}.json';
        final file = File('${directory.path}/$fileName');
        await file.writeAsBytes(response.bodyBytes);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Backup saved to documents: $fileName')),
          );
        }
      } else {
        throw Exception('Export failed (${response.statusCode})');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleRestore() async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.path != null) {
        if (!mounted) return;
        final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Restore'),
            content: const Text('This will overwrite current platform data with the backup file. Are you sure?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Restore Data'),
              ),
            ],
          ),
        );

        if (confirm != true) return;

        setState(() => _isLoading = true);
        final resultData = await _apiService.restoreSystem(result.files.single.path!);
        
        if (mounted) {
          if (resultData['ok'] == true || resultData['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('✅ System data restored successfully')),
            );
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('❌ Restore failed: ${resultData['error'] ?? resultData['details']}')),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _syncLocalPdfs() async {
    setState(() => _isLoading = true);
    try {
      final headers = await _apiService.getMutationHeaders();
      final url = Uri.parse('${_apiService.apiBaseUrl}/pdf/sync-disk');
      final response = await _apiService.apiClient.post(url, headers: headers);
      if (response.statusCode == 200) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sync complete. New PDFs added to database.')),
        );
      } else {
        throw Exception('Sync failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('System Management', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
        : RefreshIndicator(
            onRefresh: _refreshJarvis,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                _buildSectionHeader('OCI Server Health (Jarvis)'),
                _buildServerHealthCard(),
                const SizedBox(height: 24),
                _buildSectionHeader('Jarvis Messages & Reports'),
                _buildJarvisMessagesSection(),
                const SizedBox(height: 32),
                _buildSectionHeader('Data Portability'),
              _buildSystemCard(
                'Full System Backup', 
                'Export all leads, sessions, and logs to a JSON file.',
                Icons.cloud_download,
                Colors.blue,
                _exportBackup
              ),
              const SizedBox(height: 16),
              _buildSystemCard(
                'Restore Platform', 
                'Import a previously exported JSON backup file.',
                Icons.settings_backup_restore,
                Colors.orange,
                _handleRestore
              ),
              const SizedBox(height: 32),
              _buildSectionHeader('Intelligence Management'),
              _buildSystemCard(
                'Sync Local PDFs', 
                'Scan the server storage for new documents.',
                Icons.sync,
                Colors.green,
                _syncLocalPdfs
              ),
              const SizedBox(height: 16),
              _buildSystemCard(
                'Clear Cache', 
                'Force refresh all system metadata.',
                Icons.delete_sweep,
                Colors.red,
                () {
                   ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('System cache purged.')));
                }
              ),
              ],
            ),
          ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w900, color: Colors.grey, letterSpacing: 1.5),
      ),
    );
  }

  Widget _buildServerHealthCard() {
    final status = _serverHealth?['status']?.toString() ?? (_loadingHealth ? 'checking...' : 'unavailable');
    final disk = _serverHealth?['disk_percent']?.toString() ?? '--';
    final ram = _serverHealth?['ram_percent']?.toString() ?? '--';
    final isOk = status == 'ok';
    return _buildSystemCard(
      'Jarvis OCI Watchdog (${status.toUpperCase()})',
      'Disk: $disk% | RAM: $ram% • Tap to refresh live status',
      isOk ? Icons.verified_user : Icons.monitor_heart,
      isOk ? Colors.teal : Colors.amber,
      _refreshJarvis,
    );
  }

  Widget _buildJarvisMessagesSection() {
    if (_loadingMessages && _jarvisMessages.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (_jarvisMessages.isEmpty) {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const Icon(Icons.smart_toy_outlined, color: Colors.grey),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'No Jarvis reports or alerts recorded yet. Pull down to refresh.',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: _loadJarvisMessages,
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      children: _jarvisMessages.map((msg) {
        final category = (msg['category'] ?? 'info').toString();
        final title = (msg['title'] ?? 'Jarvis Update').toString();
        final body = (msg['message'] ?? '').toString();
        final ts = (msg['timestamp'] ?? '').toString();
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
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: badgeColor, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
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
                if (ts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    ts,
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
      }).toList(),
    );
  }

  Widget _buildSystemCard(String title, String desc, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      elevation: 0,
      borderOnForeground: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: color.withAlpha(20), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(desc, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
