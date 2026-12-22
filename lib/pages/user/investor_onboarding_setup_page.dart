import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/localization/localization_bloc.dart';
import '../../blocs/theme/theme_bloc.dart';
import '../../services/api_service.dart';
import '../../services/notification_service.dart';
import '../../theme/board_theme.dart';
import 'user_bottom_nav_bar.dart';

class InvestorOnboardingSetupPage extends StatefulWidget {
  final bool isEditing;
  final Map<String, dynamic>? initialPreferences;

  const InvestorOnboardingSetupPage({
    super.key,
    this.isEditing = false,
    this.initialPreferences,
  });

  @override
  State<InvestorOnboardingSetupPage> createState() =>
      _InvestorOnboardingSetupPageState();
}

class _InvestorOnboardingSetupPageState
    extends State<InvestorOnboardingSetupPage> {
  final ApiService _apiService = ApiService();

  static const List<String> _goals = [
    'Capital Appreciation',
    'Residential Plot',
    'Industrial / Commercial',
    'NRI Long-Term Hold',
  ];

  static const List<String> _budgets = [
    'Under ₹15L',
    '₹15L – ₹35L',
    '₹35L – ₹75L',
    '₹75L+',
  ];

  static const List<String> _tpZones = [
    'TP 1 (Activation)',
    'TP 2 (Industrial)',
    'TP 3',
    'TP 4',
    'TP 5',
    'TP 6',
    'Airport Zone',
  ];

  static const List<String> _horizons = [
    '6–12 Months',
    '1–3 Years',
    '3–5+ Years',
  ];

  late String _selectedGoal;
  late String _selectedBudget;
  late String _selectedTp;
  late String _selectedHorizon;
  bool _siteVisitInterest = true;
  bool _pushOptIn = true;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final prefs = widget.initialPreferences ?? {};
    _selectedGoal = _matchOrDefault(prefs['goal']?.toString(), _goals);
    _selectedBudget =
        _matchOrDefault(prefs['budgetRange']?.toString(), _budgets);
    _selectedTp =
        _matchOrDefault(prefs['preferredTp']?.toString(), _tpZones);
    _selectedHorizon =
        _matchOrDefault(prefs['horizon']?.toString(), _horizons);
    if (prefs['siteVisitInterest'] is bool) {
      _siteVisitInterest = prefs['siteVisitInterest'] as bool;
    }
    _hydrateFromCacheIfEmpty();
  }

  String _matchOrDefault(String? value, List<String> options) {
    if (value != null && options.contains(value)) return value;
    return options.first;
  }

  Future<void> _hydrateFromCacheIfEmpty() async {
    if (widget.initialPreferences != null &&
        widget.initialPreferences!.isNotEmpty) {
      return;
    }
    final cached = await _apiService.getCachedOnboarding();
    if (!mounted || cached == null) return;
    final prefs = cached['preferences'] ?? cached['investor_preferences'];
    if (prefs is Map) {
      setState(() {
        _selectedGoal = _matchOrDefault(prefs['goal']?.toString(), _goals);
        _selectedBudget =
            _matchOrDefault(prefs['budgetRange']?.toString(), _budgets);
        _selectedTp =
            _matchOrDefault(prefs['preferredTp']?.toString(), _tpZones);
        _selectedHorizon =
            _matchOrDefault(prefs['horizon']?.toString(), _horizons);
        if (prefs['siteVisitInterest'] is bool) {
          _siteVisitInterest = prefs['siteVisitInterest'] as bool;
        }
      });
    }
  }

  Future<void> _saveProfile() async {
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final lang = context.read<LocalizationBloc>().state.locale.languageCode;
    final isDarkTheme =
        context.read<ThemeBloc>().state.boardTheme == AppBoardTheme.blueBoard;

    final result = await _apiService.updateUserOnboarding(
      goal: _selectedGoal,
      budgetRange: _selectedBudget,
      preferredTp: _selectedTp,
      horizon: _selectedHorizon,
      siteVisitInterest: _siteVisitInterest,
      preferredLanguage: lang,
      preferredTheme: isDarkTheme ? 'dark' : 'light',
    );

    if (_pushOptIn) {
      await NotificationService().syncTokenWithBackend();
    }

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (result['success'] == true) {
      if (widget.isEditing) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Investor preferences saved and synced.'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
        Navigator.pop(context, true);
      } else {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const UserBottomNavBar()),
          (_) => false,
        );
      }
    } else {
      setState(() {
        _error = result['error']?.toString() ??
            'Unable to save preferences right now.';
      });
    }
  }

  void _skip() {
    if (widget.isEditing) {
      Navigator.pop(context, false);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const UserBottomNavBar()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userName = context.watch<AuthBloc>().state.userName ?? 'Investor';

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : const Color(0xFF0F172A),
        elevation: 0,
        title: Text(
          widget.isEditing
              ? 'INVESTMENT PREFERENCES'
              : 'PERSONALIZE YOUR DESK',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w900,
            fontSize: 14,
            letterSpacing: 1.5,
          ),
        ),
        actions: [
          if (!widget.isEditing)
            TextButton(
              onPressed: _isSaving ? null : _skip,
              child: const Text(
                'SKIP',
                style: TextStyle(
                  color: Color(0xFFFF7A00),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0B132B), Color(0xFF1C2541)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF7A00).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        widget.isEditing
                            ? 'EDIT PREFERENCES'
                            : 'STEP 2 OF 2 • INVESTOR PROFILE',
                        style: const TextStyle(
                          color: Color(0xFFFF7A00),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Welcome, $userName',
                      style: GoogleFonts.inter(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Tell us your Dholera investment focus so we curate relevant TP maps, rate sheets, and DSIRDA updates.',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildChoiceSection(
                title: 'PRIMARY INVESTMENT GOAL',
                options: _goals,
                selected: _selectedGoal,
                isDark: isDark,
                onSelected: (v) => setState(() => _selectedGoal = v),
              ),
              const SizedBox(height: 20),
              _buildChoiceSection(
                title: 'TARGET BUDGET TIER',
                options: _budgets,
                selected: _selectedBudget,
                isDark: isDark,
                onSelected: (v) => setState(() => _selectedBudget = v),
              ),
              const SizedBox(height: 20),
              _buildChoiceSection(
                title: 'PREFERRED TP ZONE',
                options: _tpZones,
                selected: _selectedTp,
                isDark: isDark,
                onSelected: (v) => setState(() => _selectedTp = v),
              ),
              const SizedBox(height: 20),
              _buildChoiceSection(
                title: 'INVESTMENT HORIZON',
                options: _horizons,
                selected: _selectedHorizon,
                isDark: isDark,
                onSelected: (v) => setState(() => _selectedHorizon = v),
              ),
              const SizedBox(height: 20),
              Material(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    SwitchListTile(
                      value: _siteVisitInterest,
                      activeThumbColor: const Color(0xFFFF7A00),
                      title: const Text(
                        'Interested in a Free Guided Site Visit',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Priority Ahmedabad pickup & TP scheme tour',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      onChanged: (v) => setState(() => _siteVisitInterest = v),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                    ),
                    SwitchListTile(
                      value: _pushOptIn,
                      activeThumbColor: const Color(0xFFFF7A00),
                      title: const Text(
                        'DSIRDA & Infrastructure Alerts',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: const Text(
                        'Instant alerts for airport, expressway & TP circulars',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      onChanged: (v) => setState(() => _pushOptIn = v),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(
                  _error!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                ),
              ],
              const SizedBox(height: 28),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF7A00),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          widget.isEditing
                              ? 'SAVE PREFERENCES'
                              : 'COMPLETE SETUP & ENTER',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceSection({
    required String title,
    required List<String> options,
    required String selected,
    required bool isDark,
    required ValueChanged<String> onSelected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: options.map((option) {
            final isSelected = option == selected;
            return ChoiceChip(
              label: Text(option),
              selected: isSelected,
              onSelected: (_) => onSelected(option),
              selectedColor: const Color(0xFFFF7A00),
              backgroundColor:
                  isDark ? const Color(0xFF0F172A) : Colors.white,
              labelStyle: TextStyle(
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white70 : const Color(0xFF0F172A)),
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12.5,
              ),
              side: BorderSide(
                color: isSelected
                    ? const Color(0xFFFF7A00)
                    : (isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFE2E8F0)),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
