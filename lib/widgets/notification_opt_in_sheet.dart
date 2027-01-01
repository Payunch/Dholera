import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

class NotificationOptInSheet {
  static const String _lastShownKey = 'dholera_notif_prompt_last_ms';
  static const int _cooldownMs = 24 * 60 * 60 * 1000; // 24 hours
  static bool _showing = false;

  static Future<void> showIfNeeded(BuildContext context) async {
    if (_showing) return;
    final granted = await NotificationService().isPermissionGranted();
    if (granted) return;

    final prefs = await SharedPreferences.getInstance();
    final lastMs = prefs.getInt(_lastShownKey) ?? 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (nowMs - lastMs < _cooldownMs) return;

    if (!context.mounted) return;
    await show(context);
  }

  static Future<bool> show(BuildContext context) async {
    if (_showing || !context.mounted) return false;
    _showing = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_lastShownKey, DateTime.now().millisecondsSinceEpoch);

    bool enabled = false;
    try {
      final result = await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          bool requesting = false;
          String? deniedNote;

          return StatefulBuilder(
            builder: (ctx, setModalState) => Container(
              margin: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: const Color(0xFFFF7A00).withValues(alpha: 0.35),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFFF7A00), Color(0xFFEA580C)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Colors.white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF7A00)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'APP-EXCLUSIVE 8:00 AM ALERTS',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.0,
                                  color: Color(0xFFFF7A00),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Never Miss a Dholera Plot & Briefing Drop',
                              style: GoogleFonts.inter(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? Colors.white
                                    : const Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildBenefitRow(
                    isDark,
                    Icons.wb_sunny_rounded,
                    'Daily 8:00 AM Exclusive Briefings',
                    'Get our 7-day insider TP1–TP6 & Airport briefings first in the app.',
                  ),
                  const SizedBox(height: 10),
                  _buildBenefitRow(
                    isDark,
                    Icons.trending_up_rounded,
                    'Instant Price & NA Clearance Alerts',
                    'Know immediately when verified Collector NA plots or rates update.',
                  ),
                  const SizedBox(height: 10),
                  _buildBenefitRow(
                    isDark,
                    Icons.verified_user_outlined,
                    'Zero Spam — Investor-Only Signal',
                    'Only high-impact Dholera SIR updates. Turn off anytime in Profile.',
                  ),
                  if (deniedNote != null) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Text(
                        deniedNote!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.amber[200] : Colors.amber[900],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: requesting
                          ? null
                          : () async {
                              setModalState(() {
                                requesting = true;
                                deniedNote = null;
                              });
                              final status = await NotificationService()
                                  .requestPermissionAndSync();
                              if (!ctx.mounted) return;
                              if (status == AuthorizationStatus.authorized ||
                                  status == AuthorizationStatus.provisional) {
                                Navigator.pop(ctx, true);
                              } else {
                                setModalState(() {
                                  requesting = false;
                                  deniedNote =
                                      'Notifications are blocked in Android settings. Open App Info → Notifications → Allow to receive 8:00 AM Dholera alerts.';
                                });
                              }
                            },
                      icon: requesting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.bolt_rounded),
                      label: Text(
                        requesting
                            ? 'Enabling Instant Alerts...'
                            : 'Allow 8:00 AM Alerts',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFF7A00),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed:
                          requesting ? null : () => Navigator.pop(ctx, false),
                      child: Text(
                        'Maybe Later',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.grey[400] : Colors.grey[600],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
      enabled = result == true;
      if (enabled && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Alerts enabled! You will receive 8:00 AM Dholera briefings & plot drops.',
            ),
            backgroundColor: Color(0xFF16A34A),
          ),
        );
      }
    } finally {
      _showing = false;
    }
    return enabled;
  }

  static Widget _buildBenefitRow(
    bool isDark,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFFFF7A00).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFFFF7A00)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
