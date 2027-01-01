import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../apps/app_navigation.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/localization/localization_bloc.dart';
import '../blocs/localization/localization_event.dart';
import '../blocs/localization/localization_state.dart';
import '../blocs/theme/theme_bloc.dart';
import '../blocs/theme/theme_event.dart';
import '../blocs/theme/theme_state.dart';
import '../services/api_service.dart';
import '../services/app_update_service.dart';
import '../services/notification_service.dart';
import '../theme/board_theme.dart';
import '../widgets/notification_opt_in_sheet.dart';
import 'user/investor_onboarding_setup_page.dart';

class InvestorProfilePage extends StatefulWidget {
  const InvestorProfilePage({super.key});

  @override
  State<InvestorProfilePage> createState() => _InvestorProfilePageState();
}

class _InvestorProfilePageState extends State<InvestorProfilePage> {
  final ApiService _apiService = ApiService();
  String _currentVersion = '1.0.5+8';
  Map<String, dynamic>? _preferences;
  bool _onboardingCompleted = false;
  bool _dpdpConsent = true;
  bool _updatingConsent = false;
  bool _uploadingAvatar = false;
  bool _notificationsGranted = false;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) {
        setState(() {
          _currentVersion = '${info.version}+${info.buildNumber}';
        });
      }
    }).catchError((_) {});
    _loadInvestorProfileMeta();
  }

  Future<void> _loadInvestorProfileMeta() async {
    final cached = await _apiService.getCachedOnboarding();
    if (mounted && cached != null) {
      _applyOnboardingData(cached);
    }
    final resp = await _apiService.getUserOnboarding();
    if (mounted && resp['success'] == true) {
      _applyOnboardingData(resp);
    }
    final meResp = await _apiService.getMe(role: 'userInvestor');
    final notifOk = await NotificationService().isPermissionGranted();
    if (mounted) {
      setState(() => _notificationsGranted = notifOk);
    }
    if (mounted && meResp['success'] == true) {
      final user = meResp['user'] ?? meResp['data'];
      if (user is Map) {
        if (user['data_improvement_consent'] is bool) {
          setState(() {
            _dpdpConsent = user['data_improvement_consent'] as bool;
          });
        }
        final remoteName = user['name']?.toString();
        final remoteEmail = user['email']?.toString();
        final remoteAvatar = ApiService.resolveMediaUrl(user['avatar_url']?.toString());
        if (remoteName != null && remoteName.isNotEmpty) {
          context.read<AuthBloc>().add(
                AuthProfileUpdated(
                  userName: remoteName,
                  userEmail: remoteEmail ?? '',
                  userAvatarUrl: remoteAvatar,
                ),
              );
        }
      }
    }
  }

  Future<void> _pickAndUploadAvatar(BuildContext context) async {
    if (_uploadingAvatar) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: Color(0xFFFF7A00)),
                title: const Text('Choose from Gallery'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined, color: Color(0xFFFF7A00)),
                title: const Text('Take a Photo'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;

      setState(() => _uploadingAvatar = true);
      final res = await _apiService.uploadUserAvatar(File(picked.path));
      if (!mounted) return;

      if (res['success'] == true) {
        final avatarUrl = ApiService.resolveMediaUrl(
          res['avatar_url']?.toString() ?? res['user']?['avatar_url']?.toString(),
        );
        final authState = context.read<AuthBloc>().state;
        context.read<AuthBloc>().add(
              AuthProfileUpdated(
                userName: authState.userName ?? 'Investor',
                userEmail: authState.userEmail ?? '',
                userAvatarUrl: avatarUrl,
              ),
            );
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile picture updated!'),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['error']?.toString() ?? 'Failed to upload profile picture.'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not pick image: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  void _applyOnboardingData(Map<String, dynamic> data) {
    final onboarding = data['onboarding'];
    final prefs = data['preferences'] ??
        (onboarding is Map ? onboarding['preferences'] : null) ??
        data['investor_preferences'];
    setState(() {
      _onboardingCompleted =
          onboarding is Map && onboarding['completedAt'] != null;
      if (prefs is Map) {
        _preferences = Map<String, dynamic>.from(prefs);
      }
    });
  }

  void _showLanguageSelector(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final loc = context.read<LocalizationBloc>();
        final currentCode = loc.state.locale.languageCode;
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'SELECT LANGUAGE / ભાષા પસંદ કરો',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w900,
                      fontSize: 13,
                      letterSpacing: 1,
                      color: isDark
                          ? Colors.amber.shade300
                          : const Color(0xFFD97706),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _buildLangTile('English', 'English', 'en', currentCode, loc, ctx),
                _buildLangTile('ગુજરાતી', 'Gujarati', 'gu', currentCode, loc, ctx),
                _buildLangTile('हिन्दी', 'Hindi', 'hi', currentCode, loc, ctx),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLangTile(
    String nativeName,
    String engName,
    String code,
    String currentCode,
    LocalizationBloc loc,
    BuildContext sheetContext,
  ) {
    final isSelected = currentCode == code;
    return ListTile(
      leading: Icon(
        isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
        color: isSelected ? const Color(0xFFFF7A00) : Colors.grey,
      ),
      title: Text(nativeName, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(engName, style: const TextStyle(fontSize: 12)),
      onTap: () {
        loc.add(LocalizationChanged(Locale(code)));
        Navigator.pop(sheetContext);
      },
    );
  }

  void _handleLogout() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text(
            'Confirm Sign Out',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: const Text(
            'Are you sure you want to sign out from your Dholera Platform session?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                context.read<AuthBloc>().add(AuthLogoutRequested());
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  AppNavigation.resetToAuth(context);
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
              ),
              child: const Text('Sign Out'),
            ),
          ],
        );
      },
    );
  }

  void _handleDeleteAccount() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        final labels = context.read<LocalizationBloc>().state;
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(labels.translate('delete_account')),
          content: Text(labels.translate('delete_account_warning')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(labels.translate('cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final authBloc = context.read<AuthBloc>();
                final messenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(dialogContext);
                try {
                  final apiResult = await _apiService.deleteUserAccount();
                  if (apiResult['success'] != true) {
                    throw Exception(
                      apiResult['error'] ?? 'Failed to delete account.',
                    );
                  }
                  navigator.pop();
                  if (!mounted) return;
                  authBloc.add(AuthLogoutRequested());
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    AppNavigation.resetToAuth(context);
                  });
                } catch (e) {
                  navigator.pop();
                  if (mounted) {
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Failed to delete account: $e',
                        ),
                      ),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: Text(labels.translate('delete_permanently')),
            ),
          ],
        );
      },
    );
  }

  Future<void> _showEditProfileSheet(
    BuildContext context,
    String currentName,
    String currentEmail,
    bool isDark,
  ) async {
    final nameController = TextEditingController(text: currentName);
    final emailController = TextEditingController(text: currentEmail);
    final formKey = GlobalKey<FormState>();
    bool saving = false;
    String? errMsg;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'EDIT INVESTOR PROFILE',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    letterSpacing: 1.2,
                    color: const Color(0xFFFF7A00),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter at least 2 characters'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (v) {
                    final val = (v ?? '').trim();
                    if (val.isEmpty ||
                        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(val)) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                if (errMsg != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    errMsg!,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (!formKey.currentState!.validate()) return;
                                setModalState(() {
                                  saving = true;
                                  errMsg = null;
                                });
                                final res = await _apiService.updateUserProfile(
                                  name: nameController.text.trim(),
                                  email: emailController.text.trim(),
                                );
                                if (!ctx.mounted) return;
                                if (res['success'] == true) {
                                  if (mounted) {
                                    final currentAvatar =
                                        context.read<AuthBloc>().state.userAvatarUrl;
                                    context.read<AuthBloc>().add(
                                          AuthProfileUpdated(
                                            userName: nameController.text.trim(),
                                            userEmail:
                                                emailController.text.trim().toLowerCase(),
                                            userAvatarUrl: currentAvatar,
                                          ),
                                        );
                                  }
                                  Navigator.pop(ctx);
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                            'Profile updated and synced to your account & CRM.'),
                                        backgroundColor: Color(0xFF16A34A),
                                      ),
                                    );
                                  }
                                } else {
                                  setModalState(() {
                                    saving = false;
                                    errMsg = res['error']?.toString() ??
                                        'Update failed';
                                  });
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFFF7A00),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save Changes'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final authState = context.watch<AuthBloc>().state;
    final userName = authState.userName ?? 'Investor';
    final userEmail = authState.userEmail ?? '';
    final userAvatarUrl = ApiService.resolveMediaUrl(authState.userAvatarUrl);

    final initials = userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .map((p) => p[0])
        .join()
        .toUpperCase();

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(
          'INVESTOR DESK & PROFILE',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
            fontSize: 15,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
        ),
      ),
      body: RefreshIndicator(
        color: const Color(0xFFFF7A00),
        onRefresh: _loadInvestorProfileMeta,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
          children: [
          // 1. User Info Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => _pickAndUploadAvatar(context),
                  child: Stack(
                    children: [
                      CircleAvatar(
                        radius: 32,
                        backgroundColor: const Color(0xFFFF7A00),
                        backgroundImage: userAvatarUrl != null
                            ? NetworkImage(userAvatarUrl)
                            : null,
                        child: _uploadingAvatar
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : (userAvatarUrl == null
                                ? Text(
                                    initials.isEmpty ? 'U' : initials,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 20,
                                    ),
                                  )
                                : null),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: const Color(0xFFFF7A00),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.camera_alt_rounded,
                            size: 13,
                            color: Color(0xFFFF7A00),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900,
                          fontSize: 18,
                          color:
                              isDark ? Colors.white : const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      if (userEmail.isNotEmpty)
                        Text(
                          userEmail,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFF7A00).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'VERIFIED INVESTOR',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: Color(0xFFFF7A00),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Edit Name & Email',
                  onPressed: () => _showEditProfileSheet(context, userName, userEmail, isDark),
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF7A00).withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: Color(0xFFFF7A00),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // 1b. 8:00 AM Exclusive Alerts Card
          InkWell(
            onTap: () async {
              if (_notificationsGranted) {
                await NotificationService().syncTokenWithBackend();
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('8:00 AM Dholera alerts are active on this device.'),
                    backgroundColor: Color(0xFF16A34A),
                  ),
                );
              } else {
                final enabled = await NotificationOptInSheet.show(context);
                if (mounted && enabled) {
                  setState(() => _notificationsGranted = true);
                }
              }
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: _notificationsGranted
                      ? const Color(0xFF16A34A).withValues(alpha: 0.35)
                      : const Color(0xFFFF7A00).withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: (_notificationsGranted
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFFF7A00))
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _notificationsGranted
                          ? Icons.notifications_active_rounded
                          : Icons.notifications_off_outlined,
                      size: 20,
                      color: _notificationsGranted
                          ? const Color(0xFF16A34A)
                          : const Color(0xFFFF7A00),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _notificationsGranted
                              ? '8:00 AM Exclusive Alerts Active'
                              : 'Enable 8:00 AM Exclusive Alerts',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w800,
                            fontSize: 13.5,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _notificationsGranted
                              ? 'Receiving 7-day briefings & verified plot updates.'
                              : 'Tap to allow daily 8 AM Dholera briefings & rate drops.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: (_notificationsGranted
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFFF7A00))
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _notificationsGranted ? 'ON' : 'ENABLE',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        color: _notificationsGranted
                            ? const Color(0xFF16A34A)
                            : const Color(0xFFFF7A00),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 22),

          // 2. Investor Preferences & Onboarding Status Card
          _buildSectionHeader('INVESTMENT PREFERENCES', isDark),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _onboardingCompleted
                          ? Icons.verified_rounded
                          : Icons.tune_rounded,
                      color: const Color(0xFFFF7A00),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _onboardingCompleted
                            ? 'Tailored Investor Profile Active'
                            : 'Complete Your Investor Profile',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final saved = await Navigator.push<bool>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => InvestorOnboardingSetupPage(
                              isEditing: true,
                              initialPreferences: _preferences,
                            ),
                          ),
                        );
                        if (saved == true) {
                          await _loadInvestorProfileMeta();
                        }
                      },
                      child: Text(
                        _onboardingCompleted ? 'Edit' : 'Setup',
                        style: const TextStyle(
                          color: Color(0xFFFF7A00),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_preferences != null && _preferences!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_preferences!['goal'] != null)
                        _prefChip(_preferences!['goal'].toString(), isDark),
                      if (_preferences!['budgetRange'] != null)
                        _prefChip(
                          _preferences!['budgetRange'].toString(),
                          isDark,
                        ),
                      if (_preferences!['preferredTp'] != null)
                        _prefChip(
                          _preferences!['preferredTp'].toString(),
                          isDark,
                        ),
                      if (_preferences!['horizon'] != null)
                        _prefChip(_preferences!['horizon'].toString(), isDark),
                    ],
                  ),
                ] else
                  Text(
                    'Set your goal, budget tier, and preferred TP zone to receive relevant plot alerts.',
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 3. Direct Senior Advisory Desk (Naresh Gohel)
          _buildSectionHeader('DIRECT INVESTOR DESK', isDark),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0F172A) : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.support_agent_rounded,
                        color: Colors.green,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Naresh Gohel',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Senior Dholera SIR Consultant & Land Desk',
                            style: TextStyle(color: Colors.grey, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _launchUrl(
                          'https://wa.me/919265496846?text=Hello%20Naresh%20bhai%2C%20I%20need%20expert%20consultation%20regarding%20Dholera%20SIR%20plots%20and%20TP%20schemes.',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF25D366),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.chat_bubble_outline, size: 16),
                        label: const Text(
                          'WhatsApp',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _launchUrl('tel:+918200448270'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFCBD5E1),
                          ),
                        ),
                        icon: const Icon(Icons.phone_outlined, size: 16),
                        label: const Text(
                          'Call Desk',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    onPressed: () => _launchUrl(
                      'https://wa.me/919265496846?text=Hi%20Naresh,%20I%20would%20like%20to%20request%20a%20free%20on-site%20visit%20and%20land%20records%20verification%20in%20Dholera.',
                    ),
                    icon: const Icon(
                      Icons.calendar_month_outlined,
                      size: 16,
                      color: Color(0xFFFF7A00),
                    ),
                    label: const Text(
                      'Request Free On-Site Visit & Land Records Verification',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFFFF7A00),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 4. Preferences, Privacy & Account Actions
          _buildSectionHeader('APP PREFERENCES & PRIVACY', isDark),
          const SizedBox(height: 10),
          Material(
            color: isDark ? const Color(0xFF0F172A) : Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(
                color:
                    isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(
                    Icons.language_rounded,
                    color: Color(0xFFFF7A00),
                  ),
                  title: const Text(
                    'Language',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'English • ગુજરાતી • हिन्दी',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BlocBuilder<LocalizationBloc, LocalizationState>(
                        builder: (context, loc) {
                          final code = loc.locale.languageCode;
                          final name = code == 'gu'
                              ? 'ગુજરાતી'
                              : (code == 'hi' ? 'हिन्दी' : 'English');
                          return Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: Color(0xFFFF7A00),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: Colors.grey,
                      ),
                    ],
                  ),
                  onTap: () => _showLanguageSelector(context),
                ),
                _buildDivider(isDark),
                BlocBuilder<ThemeBloc, ThemeState>(
                  builder: (context, themeState) {
                    final isDarkMode =
                        themeState.boardTheme == AppBoardTheme.blueBoard;
                    return SwitchListTile(
                      secondary: Icon(
                        isDarkMode
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        color: const Color(0xFFFF7A00),
                      ),
                      title: const Text(
                        'Dark Mode',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      value: isDarkMode,
                      activeThumbColor: const Color(0xFFFF7A00),
                      onChanged: (val) {
                        context.read<ThemeBloc>().add(
                              ThemeChanged(
                                val
                                    ? AppBoardTheme.blueBoard
                                    : AppBoardTheme.standard,
                              ),
                            );
                      },
                    );
                  },
                ),
                _buildDivider(isDark),
                SwitchListTile(
                  secondary: const Icon(
                    Icons.privacy_tip_outlined,
                    color: Color(0xFFFF7A00),
                  ),
                  title: const Text(
                    'DPDP Personalization Consent',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: const Text(
                    'Allow tailored TP & market alerts',
                    style: TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  value: _dpdpConsent,
                  activeThumbColor: const Color(0xFFFF7A00),
                  onChanged: _updatingConsent
                      ? null
                      : (val) async {
                          setState(() {
                            _dpdpConsent = val;
                            _updatingConsent = true;
                          });
                          final res = await _apiService.updateUserConsent(val);
                          if (mounted) {
                            setState(() => _updatingConsent = false);
                            if (res['success'] != true) {
                              setState(() => _dpdpConsent = !val);
                            }
                          }
                        },
                ),
                _buildDivider(isDark),
                ListTile(
                  leading: const Icon(
                    Icons.system_update_rounded,
                    color: Color(0xFFFF7A00),
                  ),
                  title: const Text(
                    'App Updates',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: Text(
                    'Installed Build: v$_currentVersion',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: Colors.grey,
                  ),
                  onTap: () {
                    AppUpdateService().checkForUpdates(
                      context,
                      silent: false,
                      forcePrompt: true,
                    );
                  },
                ),
                _buildDivider(isDark),
                ListTile(
                  leading: const Icon(
                    Icons.logout_rounded,
                    color: Colors.redAccent,
                  ),
                  title: const Text(
                    'Sign Out',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.redAccent,
                    ),
                  ),
                  onTap: _handleLogout,
                ),
                _buildDivider(isDark),
                ListTile(
                  leading: const Icon(
                    Icons.delete_forever_rounded,
                    color: Colors.red,
                  ),
                  title: const Text(
                    'Delete Account',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.red,
                    ),
                  ),
                  onTap: _handleDeleteAccount,
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              'Dholera SIR Growth Platform • v$_currentVersion',
              style: TextStyle(
                fontSize: 11.5,
                color: isDark ? Colors.grey[600] : Colors.grey[400],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
      ),
    );
  }

  Widget _prefChip(String text, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFF7A00).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isDark ? Colors.amber.shade200 : const Color(0xFFC2410C),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
          color: isDark ? Colors.grey[400] : Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 54,
      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
    );
  }
}
