import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/responsive.dart';
import '../widgets/cookie_consent_banner.dart';

/// Full In-App Viewer for MatCare Legal Policies.
/// Includes Privacy Policy, Terms of Service, and Cookie Policy.
class PolicyViewerScreen extends StatefulWidget {
  final int initialTab;

  const PolicyViewerScreen({super.key, this.initialTab = 0});

  @override
  State<PolicyViewerScreen> createState() => _PolicyViewerScreenState();
}

class _PolicyViewerScreenState extends State<PolicyViewerScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTab.clamp(0, 2),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MatCareTheme.pageColor(context),
      appBar: AppBar(
        title: const Text('Legal & Policies'),
        backgroundColor: MatCareTheme.pageColor(context),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: MatCareTheme.primaryPink,
          labelColor: MatCareTheme.primaryPink,
          unselectedLabelColor: MatCareTheme.mutedColor(context),
          tabs: const [
            Tab(text: 'Privacy Policy'),
            Tab(text: 'Terms of Use'),
            Tab(text: 'Cookie Policy'),
          ],
        ),
      ),
      body: ResponsiveContent(
        maxWidth: 760,
        child: TabBarView(
          controller: _tabController,
          children: [_buildPrivacyTab(), _buildTermsTab(), _buildCookieTab()],
        ),
      ),
    );
  }

  Widget _buildPrivacyTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _calloutBox(
          icon: Icons.shield_outlined,
          color: MatCareTheme.success,
          title: 'Privacy and storage',
          body: 'MatCare stores local maternal health records on your device using Android Keystore-backed storage or Apple Keychain. If you sign in and account sync is configured, your pregnancy profile and weight may also be stored with your MatCare account. Medical documents you upload are stored separately in private, account-linked cloud storage. We do not sell your health data.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('1. Core Privacy Architecture'),
        _bodyParagraph(
          'MatCare provides local tracking and optional account-linked services. Local copies of profile and tracker records are stored on this device; a signed-in account with API sync configured can also store the pregnancy profile and weight. Uploaded medical documents and partner-sharing records use account-linked cloud services.',
        ),
        _bulletPoint(
          'Local storage for health records, with encrypted backup and restore tools in Settings.',
        ),
        _bulletPoint(
          'Some account, partner-sharing, and cloud document features require sign-in and service configuration.',
        ),
        _bulletPoint(
          'No sale, brokering, or advertising monetization of health records.',
        ),
        _bulletPoint(
          'AI requests and meal images are sent to Google Gemini through MatCare services only after you review the in-app disclosure.',
        ),
        _bulletPoint(
          'Partner access is controlled by account permissions approved by the account owner and can be revoked.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('2. Network Features & Disclosures'),
        _bulletPoint(
          'AI Care: Your prompt and recent conversation are sent through MatCare’s Cloudflare Worker to Google Gemini after consent. Profile context is excluded unless you enable it. Google may use prompts and responses from a free-tier API project to improve its products. Avoid identifying or sensitive medical details.',
        ),
        _bulletPoint(
          'Calorie Scanner: Meal photos you submit are sent through MatCare services to Google Gemini for an estimate. MatCare does not store the image in your medical-document gallery.',
        ),
        _bulletPoint(
          'Care Locator: OpenFreeMap receives the visible map area and network address. Facility searches send rounded coordinates to MatCare to query OpenStreetMap; route previews send endpoints to OSRM.',
        ),
        const SizedBox(height: 16),
        _calloutBox(
          icon: Icons.medical_services_outlined,
          color: MatCareTheme.warning,
          title: 'Medical Disclaimer',
          body: 'MatCare is not a medical device and does not diagnose, treat, cure, or prevent any medical condition. Consult a healthcare professional for medical advice, diagnosis, or treatment. In an emergency in Kenya, call 999, 112, 911, or 922, or seek immediate emergency care.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('3. Data Retention and Erasure'),
        _bodyParagraph(
          'Delete on-device MatCare data in Settings to remove local records. Settings can create a password-encrypted backup; the password is required to restore it. Account-linked cloud deletion is available only in builds where account deletion is enabled. The current build’s Settings screen explains whether that option is available.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildTermsTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _calloutBox(
          icon: Icons.warning_amber_rounded,
          color: MatCareTheme.emergency,
          title: 'Emergency Medical Notice',
          body: 'MatCare does not provide emergency dispatch or real-time clinical monitoring. If you believe this is a medical emergency, seek immediate hospital emergency care or call 999 / 112 / 911 / 922 in Kenya.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('1. Agreement to Terms'),
        _bodyParagraph(
          'By using MatCare, you agree to these Terms. If you do not agree with any part, please refrain from using the application.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('2. Educational Nature of AI and Scanning'),
        _bodyParagraph(
          'The AI Care companion and Calorie Scanner provide informational approximations. They are not intended as clinical diagnostic tools or individualized medical prescriptions.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('3. User Security Responsibilities'),
        _bodyParagraph(
          'Because your health data is stored locally with hardware-backed encryption, you are responsible for maintaining your device security lock and safekeeping any backup passwords you generate.',
        ),
        const SizedBox(height: 16),
        _sectionHeader('4. Limitation of Liability'),
        _bodyParagraph(
          'To the maximum extent permitted by applicable law, MatCare Health is not liable for indirect, incidental, or personal health consequences resulting from reliance on the informational features of the app.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildCookieTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _calloutBox(
          icon: Icons.cookie_outlined,
          color: MatCareTheme.primaryPink,
          title: 'Cookie & Tracking Notice',
          body: 'We never use advertising cookies or cross-site tracking pixels. We use strictly necessary local storage for your encrypted records and language preferences. Non-essential diagnostics are strictly consent-gated.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: MatCareTheme.primaryPink,
            foregroundColor: MatCareTheme.onAccentColor(context),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          onPressed: () => showCookieConsentModal(context),
          icon: const Icon(Icons.tune_rounded),
          label: const Text(
            'Manage Cookie & Tracking Preferences',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 20),
        _sectionHeader('Storage & Tracking Categories'),
        _categoryTile(
          title: '1. Strictly Necessary Storage',
          badge: 'Always Active',
          desc: 'Hardware encryption keys (Keystore/Keychain), user language code, and session safety. Cannot be disabled.',
        ),
        const SizedBox(height: 10),
        _categoryTile(
          title: '2. Functional & Map Cache',
          badge: 'Configurable',
          desc: 'Caches vector map assets to reduce network bandwidth and remembers UI state.',
        ),
        const SizedBox(height: 10),
        _categoryTile(
          title: '3. Analytics & Diagnostics',
          badge: 'Opt-in Only',
          desc: 'Anonymous crash reporting and performance metrics. Never shared with third-party advertisers.',
        ),
        const SizedBox(height: 20),
        _sectionHeader('Your Consent Choices'),
        _bodyParagraph(
          'You may change your tracking and cookie preferences at any time by tapping the button above or navigating to Settings > Legal & Policies.',
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          color: MatCareTheme.textColor(context),
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _bodyParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          color: MatCareTheme.mutedColor(context),
          fontSize: 13,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _bulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(
              color: MatCareTheme.accentTextColor(context),
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: MatCareTheme.mutedColor(context),
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _calloutBox({
    required IconData icon,
    required Color color,
    required String title,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: TextStyle(
                    color: MatCareTheme.textColor(context),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryTile({
    required String title,
    required String badge,
    required String desc,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: MatCareTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: MatCareTheme.borderColor(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: MatCareTheme.textColor(context),
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badge == 'Always Active'
                      ? MatCareTheme.primaryDark
                      : MatCareTheme.secondarySurfaceColor(context),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: badge == 'Always Active'
                        ? Colors.white
                        : MatCareTheme.mutedColor(context),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            desc,
            style: TextStyle(
              color: MatCareTheme.mutedColor(context),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
