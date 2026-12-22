import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/api_service.dart';

class TermsPage extends StatefulWidget {
  const TermsPage({super.key});

  @override
  State<TermsPage> createState() => _TermsPageState();
}

class _TermsPageState extends State<TermsPage> {
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _apiService.trackActivity('Terms & Conditions');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF020617) : const Color(0xFFF8FAFC),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 230,
            pinned: true,
            backgroundColor: const Color(0xFF0B132B),
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Terms & Conditions',
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/arialviewdholeraexpress.webp',
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF0F172A)),
                  ),
                  Container(color: Colors.black.withValues(alpha: 0.6)),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildTag('LEGAL'),
                  const SizedBox(height: 20),
                  Text(
                    'TERMS OF SERVICE',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'These terms explain the rules for using Dholera Platform, your account, and your responsibilities.',
                    style: TextStyle(
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                      fontSize: 15.5,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Effective date: August 9, 2026',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Contact: gohelnaresh7707@gmail.com',
                    style: TextStyle(
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 32),
                  _buildContent(isDark),
                  const SizedBox(height: 40),
                  _buildCTA(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
      ),
    );
  }

  Widget _buildContent(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('1. Acceptance of Terms', isDark),
        _buildSectionText('By creating an account or using the app, you agree to these Terms. If you do not agree, do not use the service.', isDark),

        _buildSectionTitle('2. Accounts and passwords', isDark),
        _buildSectionText('You are responsible for keeping your login credentials confidential and for all activity under your account. You must provide accurate information and update it when it changes.', isDark),
        _buildSectionText('If you believe your account was accessed without permission, contact us immediately so we can help secure it.', isDark),

        _buildSectionTitle('3. Acceptable use', isDark),
        _buildSectionText('You agree not to misuse the platform, including by uploading unlawful, harmful, defamatory, misleading, or infringing content; attempting unauthorized access; scraping or abusing the service; or interfering with the app, backend, or security controls.', isDark),

        _buildSectionTitle('4. User content', isDark),
        _buildSectionText('You keep ownership of the content you submit, but you give us the limited right to host, store, display, and process it so the app can function. You are responsible for making sure your content is lawful and accurate. We may remove or restrict content that violates these terms or applicable law.', isDark),

        _buildSectionTitle('5. Information provided in the app', isDark),
        _buildSectionText('Content in the app is for general information only. It is not legal, financial, tax, or investment advice. You should verify important information independently before making decisions.', isDark),

        _buildSectionTitle('6. Third-party services', isDark),
        _buildSectionText('The app may use third-party providers for authentication, hosting, messaging, storage, analytics, and notifications. Their use is subject to their own terms and privacy policies.', isDark),

        _buildSectionTitle('7. Suspension and deletion', isDark),
        _buildSectionText('We may suspend or terminate access if we believe the account or content violates these terms, causes security risk, or creates legal exposure. You may also delete your account from the app settings or request deletion through our contact channels.', isDark),

        _buildSectionTitle('8. Disclaimer and limitation of liability', isDark),
        _buildSectionText('The service is provided on an as-is and as-available basis. To the maximum extent permitted by law, we disclaim warranties of uninterrupted availability, accuracy, and fitness for a particular purpose.', isDark),
        _buildSectionText('To the maximum extent permitted by law, Dholera Platform is not liable for indirect, incidental, special, or consequential damages arising from your use of the app.', isDark),

        _buildSectionTitle('9. Changes to these terms', isDark),
        _buildSectionText('We may update these terms from time to time. Continued use of the app after an update means you accept the revised terms.', isDark),

        _buildSectionTitle('10. Contact', isDark),
        _buildSectionText('For questions about these terms or account deletion, contact gohelnaresh7707@gmail.com or use the in-app Contact Us page.', isDark),
      ],
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isDark ? Colors.white : const Color(0xFF0F172A),
        ),
      ),
    );
  }

  Widget _buildSectionText(String text, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 15,
          color: isDark ? Colors.grey[300] : Colors.grey[700],
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildCTA() {
    return Container(
      padding: const EdgeInsets.all(32),
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0B132B),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Text(
            'HAVE QUESTIONS?',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900, height: 1.2),
          ),
          const SizedBox(height: 16),
          const Text(
            'Our experts are here to help you navigate Dholera.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white54, fontSize: 14, letterSpacing: 0.5),
          ),
          const SizedBox(height: 32),
          const Text(
            'If you want to delete your account, use the app settings or contact us using the details above.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () async {
              final uri = Uri.parse('https://www.dholeraplatform.com/contact');
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('CONTACT US', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
