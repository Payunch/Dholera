import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../blocs/leads/leads_bloc.dart';
import '../blocs/leads/leads_event.dart';
import '../blocs/leads/leads_state.dart';
import '../config/api_config.dart';
import '../models/lead.dart';
import '../services/api_service.dart';
import '../theme/app_colors.dart';

class LeadsPage extends StatefulWidget {
  const LeadsPage({super.key});

  @override
  State<LeadsPage> createState() => _LeadsPageState();
}

class _LeadsPageState extends State<LeadsPage> {
  String _filter = 'all';

  List<Lead> _applyFilter(List<Lead> leads) {
    switch (_filter) {
      case 'returning':
        return leads.where((l) => l.returningVisitor || l.visitCount > 1).toList();
      case 'app':
        return leads.where((l) => l.isAppUserSynced).toList();
      case 'hot':
        return leads.where((l) => l.score >= 50 || l.status.toLowerCase() == 'hot').toList();
      default:
        return leads;
    }
  }

  Widget _buildFilterChip(String key, String label, int count, bool isDark) {
    final selected = _filter == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text('$label ($count)'),
        selected: selected,
        selectedColor: Colors.amber.withValues(alpha: 0.25),
        labelStyle: TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.bold : FontWeight.w500,
          color: selected ? Colors.amber[800] : (isDark ? Colors.white70 : Colors.black87),
        ),
        onSelected: (_) => setState(() => _filter = key),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF020617) : AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Leads CRM',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: isDark ? Colors.white : AppColors.textPrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            onPressed: () => _showExportOptions(context),
            tooltip: 'Export Data',
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context
                .read<LeadsBloc>()
                .add(const FetchLeadsRequested(refresh: true)),
            tooltip: 'Refresh Vault',
          ),
        ],
      ),
      body: BlocBuilder<LeadsBloc, LeadsState>(
        builder: (context, state) {
          if (state.status == LeadsStatus.loading && state.leads.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.amber),
            );
          }

          if (state.status == LeadsStatus.failure && state.leads.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(state.errorMessage ?? 'Unknown error occurred'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context
                        .read<LeadsBloc>()
                        .add(const FetchLeadsRequested(refresh: true)),
                    child: const Text('RETRY'),
                  ),
                ],
              ),
            );
          }

          final leads = state.leads;
          if (leads.isEmpty) {
            return const Center(child: Text('No leads found in the vault.'));
          }

          final returningCount =
              leads.where((l) => l.returningVisitor || l.visitCount > 1).length;
          final appCount = leads.where((l) => l.isAppUserSynced).length;
          final hotCount = leads
              .where((l) => l.score >= 50 || l.status.toLowerCase() == 'hot')
              .length;
          final filteredLeads = _applyFilter(leads);

          return Column(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    _buildFilterChip('all', 'All', leads.length, isDark),
                    _buildFilterChip('returning', 'Returning', returningCount, isDark),
                    _buildFilterChip('app', 'App Users', appCount, isDark),
                    _buildFilterChip('hot', 'Hot', hotCount, isDark),
                  ],
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: Colors.amber,
                  onRefresh: () async {
                    context
                        .read<LeadsBloc>()
                        .add(const FetchLeadsRequested(refresh: true));
                  },
                  child: filteredLeads.isEmpty
                      ? const Center(child: Text('No leads match this filter.'))
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredLeads.length,
                          itemBuilder: (context, index) {
                            final lead = filteredLeads[index];
                            return _LeadCard(lead: lead);
                          },
                        ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showExportOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Export Intelligence',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.people, color: Colors.amber),
            title: const Text('Export Leads (Excel)'),
            onTap: () {
              Navigator.pop(sheetContext);
              _exportData(
                context,
                ApiConfig.exportLeadsEndpoint,
                'leads_export',
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.backup, color: Colors.teal),
            title: const Text('Full System Backup (JSON)'),
            subtitle: const Text('For complete database recovery'),
            onTap: () {
              Navigator.pop(sheetContext);
              _exportData(
                context,
                ApiConfig.systemBackupEndpoint,
                'dholera_full_backup.json',
              );
            },
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.upload_file, color: Colors.blue),
            title: const Text('Import Leads (CSV or Excel)'),
            onTap: () {
              Navigator.pop(sheetContext);
              _importData(context);
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Future<void> _exportData(
    BuildContext context,
    String endpoint,
    String filename,
  ) async {
    try {
      final apiService = ApiService();
      final response = await apiService.downloadExport(endpoint);

      if (response.statusCode == 200) {
        final directory = await getApplicationDocumentsDirectory();
        final ext = filename.endsWith('json') ? 'json' : 'xlsx';
        final filePath =
            '${directory.path}/${filename}_${DateTime.now().millisecondsSinceEpoch}.$ext';
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Export ready: $filename')),
          );
          await Share.shareXFiles(
            [XFile(filePath)],
            text: 'Dholera Export: $filename',
          );
        }
      } else {
        throw Exception('Failed to download export');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importData(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx'],
        withData: true,
      );

      if (result != null) {
        final selectedFile = result.files.single;

        if (selectedFile.path == null && selectedFile.bytes == null) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'The selected file could not be read. Please try again.',
                ),
              ),
            );
          }
          return;
        }

        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Importing leads...')),
        );

        final apiService = ApiService();
        final response = await apiService.importLeads(
          selectedFile.path ?? selectedFile.name,
          bytes: selectedFile.bytes,
          fileName: selectedFile.name,
        );

        if (context.mounted) {
          if (response.containsKey('success') && response['success'] == true) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(response['message'] ?? 'Import successful'),
              ),
            );
            context
                .read<LeadsBloc>()
                .add(const FetchLeadsRequested(refresh: true));
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(response['error'] ?? 'Import failed')),
            );
          }
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }
}

class _LeadCard extends StatelessWidget {
  final Lead lead;
  const _LeadCard({required this.lead});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppColors.textPrimary;
    final textSecondary = isDark ? Colors.grey[400]! : AppColors.textSecondary;
    final prefs = lead.investorPreferences;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
        ),
      ),
      color: isDark ? const Color(0xFF0F172A) : AppColors.surface,
      elevation: 2,
      child: InkWell(
        onTap: () => _showLeadDetails(context, lead),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.amber.withValues(alpha: 0.16),
                    child: Text(
                      lead.name.isNotEmpty ? lead.name[0].toUpperCase() : '?',
                      style: const TextStyle(
                        color: Colors.amber,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lead.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        Text(
                          DateFormat('MMM dd, yyyy • hh:mm a')
                              .format(lead.createdAt.toLocal()),
                          style: TextStyle(fontSize: 12, color: textSecondary),
                        ),
                        if ((lead.returningVisitor || lead.visitCount > 1) &&
                            lead.updatedAt != null)
                          Text(
                            'Last visit: ${DateFormat('MMM dd, yyyy • hh:mm a').format(lead.updatedAt!.toLocal())}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.purple,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  _StatusBadge(status: lead.status),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (lead.returningVisitor || lead.visitCount > 1)
                    _MetaPill(
                      label: 'RETURNING (${lead.visitCount}x)',
                      color: Colors.purple,
                      icon: Icons.repeat_rounded,
                    ),
                  if (lead.isAppUserSynced)
                    _MetaPill(
                      label: lead.userId != null
                          ? 'APP USER #${lead.userId}'
                          : 'APP SIGNUP',
                      color: Colors.amber,
                      icon: Icons.verified_user_rounded,
                    ),
                  if (lead.whatsappStatus != null &&
                      lead.whatsappStatus!.isNotEmpty)
                    _WhatsAppPill(
                      status: lead.whatsappStatus!,
                      sentCount: lead.whatsappSentCount,
                    ),
                  if (prefs != null && prefs['goal'] != null)
                    _MetaPill(
                      label: prefs['goal'].toString(),
                      color: Colors.lightBlueAccent,
                      icon: Icons.flag_outlined,
                    ),
                  if (prefs != null && prefs['budgetRange'] != null)
                    _MetaPill(
                      label: prefs['budgetRange'].toString(),
                      color: Colors.tealAccent,
                      icon: Icons.account_balance_wallet_outlined,
                    ),
                ],
              ),
              const Divider(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _InfoItem(
                    label: 'MOBILE',
                    value: lead.phone,
                    valueColor: textPrimary,
                  ),
                  _InfoItem(
                    label: 'SOURCE',
                    value: lead.source,
                    valueColor: textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => launchUrl(Uri.parse('tel:${lead.phone}')),
                      icon: const Icon(Icons.phone, size: 18),
                      label: const Text('CALL'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final msg = Uri.encodeComponent(
                          'Hello ${lead.name}, thank you for your interest in Dholera SIR.',
                        );
                        launchUrl(
                          Uri.parse('https://wa.me/91${lead.phone}?text=$msg'),
                        );
                      },
                      icon: const Icon(Icons.message, size: 18),
                      label: const Text('WHATSAPP'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLeadDetails(BuildContext context, Lead lead) {
    final prefs = lead.investorPreferences;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
              ),
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lead.name,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              Text(
                                'LEAD #${lead.id}${lead.userId != null ? ' • APP USER #${lead.userId}' : ''}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.grey,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (lead.isPro)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.orange.withAlpha(20),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'PRO',
                              style: TextStyle(
                                color: Colors.orange,
                                fontWeight: FontWeight.w900,
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    _sectionHeader('Contact Information'),
                    _detailItem(
                      Icons.phone,
                      'Phone',
                      lead.phone,
                      color: Colors.green,
                    ),
                    if (lead.email != null && lead.email!.isNotEmpty)
                      _detailItem(
                        Icons.email_outlined,
                        'Email',
                        lead.email!,
                        color: Colors.blue,
                      ),
                    if (prefs != null && prefs.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('Investor Preferences'),
                      if (prefs['goal'] != null)
                        _detailItem(
                          Icons.flag_outlined,
                          'Investment Goal',
                          prefs['goal'].toString(),
                        ),
                      if (prefs['budgetRange'] != null)
                        _detailItem(
                          Icons.account_balance_wallet_outlined,
                          'Budget Tier',
                          prefs['budgetRange'].toString(),
                        ),
                      if (prefs['preferredTp'] != null)
                        _detailItem(
                          Icons.map_outlined,
                          'Preferred TP Zone',
                          prefs['preferredTp'].toString(),
                        ),
                      if (prefs['horizon'] != null)
                        _detailItem(
                          Icons.schedule_outlined,
                          'Horizon',
                          prefs['horizon'].toString(),
                        ),
                    ],
                    if (lead.whatsappStatus != null ||
                        lead.whatsappSentCount > 0 ||
                        lead.whatsappErrorMessage != null) ...[
                      const SizedBox(height: 20),
                      _sectionHeader('WhatsApp Delivery Status'),
                      _detailItem(
                        Icons.chat_outlined,
                        'Delivery Status',
                        '${(lead.whatsappStatus ?? 'pending').toUpperCase()} (${lead.whatsappSentCount} sent)',
                        color: lead.whatsappStatus == 'failed'
                            ? Colors.red
                            : Colors.green,
                      ),
                      if (lead.whatsappErrorMessage != null &&
                          lead.whatsappErrorMessage!.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            lead.whatsappErrorMessage!,
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontSize: 12,
                            ),
                          ),
                        ),
                    ],
                    const SizedBox(height: 20),
                    _sectionHeader('Intelligence Data'),
                    Row(
                      children: [
                        Expanded(
                          child: _statBox(
                            'Active Time',
                            '${(lead.timeSpent / 60).round()}m',
                            Icons.timer,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _statBox(
                            'Visits',
                            lead.visitCount.toString(),
                            Icons.repeat,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _detailItem(Icons.source, 'Entry Source', lead.source),
                    _detailItem(
                      Icons.calendar_today,
                      'First Contact',
                      DateFormat('dd MMM yyyy, hh:mm a')
                          .format(lead.createdAt),
                    ),
                    const SizedBox(height: 20),
                    _sectionHeader('Technical Fingerprint'),
                    Container(
                      padding: const EdgeInsets.all(20),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.blueGrey[900],
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        lead.browserFingerprint ?? 'Not captured',
                        style: const TextStyle(
                          color: Colors.greenAccent,
                          fontFamily: 'monospace',
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _sectionHeader('User Journey (Pages)'),
                    if (lead.visitedPagesList != null &&
                        lead.visitedPagesList!.isNotEmpty)
                      ...lead.visitedPagesList!.map(
                        (p) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blueGrey[50],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.description,
                                  size: 14,
                                  color: Colors.grey,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    p,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      const Text(
                        'No page data recorded',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    const SizedBox(height: 32),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                launchUrl(Uri.parse('tel:${lead.phone}')),
                            icon: const Icon(Icons.phone),
                            label: const Text('CALL'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () => launchUrl(
                              Uri.parse(
                                'https://wa.me/91${lead.phone.replaceFirst('+', '')}',
                              ),
                            ),
                            icon: const Icon(Icons.message),
                            label: const Text('WHATSAPP'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text('CLOSE DOSSIER'),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _statBox(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blueGrey[50],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.orange),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F172A),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailItem(
    IconData icon,
    String label,
    String value, {
    Color? color,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (color ?? Colors.orange).withAlpha(20),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 18, color: color ?? Colors.orange),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;

  const _MetaPill({
    required this.label,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _WhatsAppPill extends StatelessWidget {
  final String status;
  final int sentCount;

  const _WhatsAppPill({required this.status, required this.sentCount});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final Color color = normalized == 'failed'
        ? Colors.redAccent
        : (normalized == 'skipped' ? Colors.orangeAccent : Colors.green);
    return _MetaPill(
      label: 'WA ${status.toUpperCase()}${sentCount > 0 ? ' ($sentCount)' : ''}',
      color: color,
      icon: Icons.chat_bubble_outline_rounded,
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color = Colors.orange;
    if (status == 'Verified' || status == 'Converted') color = Colors.green;
    if (status == 'Contacted') color = Colors.blue;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _InfoItem({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}
