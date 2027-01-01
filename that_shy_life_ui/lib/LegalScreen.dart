import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Displays the Privacy Policy and Terms of Service as two tabs.
/// Content is hardcoded in [_buildPrivacyPolicy] and [_buildTermsOfService]
/// rather than fetched remotely -- update both manually when legal text changes.
class LegalScreen extends StatelessWidget {
  const LegalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Legal'),
          backgroundColor: AppTheme.surface,
          foregroundColor: AppTheme.primary,
          elevation: 1,
          scrolledUnderElevation: 0,
          bottom: TabBar(
            labelColor: AppTheme.primary,
            indicatorColor: AppTheme.primary,
            tabs: const [
              Tab(text: 'Privacy Policy'),
              Tab(text: 'Terms of Service'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildPrivacyPolicy(),
            _buildTermsOfService(),
          ],
        ),
      ),
    );
  }

  Widget _buildPrivacyPolicy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Privacy Policy'),
          _sub('Effective Date: January 1, 2027'),
          _body('That Shy Life operates the That Shy Life journaling app. '
              'This Privacy Policy explains what we collect, how we use it and '
              'who processes it.'),
          _heading2('Information We Collect'),
          _body('We collect only what is needed to run the app:\n\n• '
              'Email address – to identify your account.\n• Password – stored '
              'securely, encrypted and never in plain text.\n• Journal titles, '
              'entries and social battery readings'),
          _heading2('How We Use Your Information'),
          _body('We use your data to provide the app\'s features. We do not use '
              'it for advertising or profiling.'),
          _heading2('Voice Typing'),
          _body('Voice typing uses your device\'s or browser\'s speech '
              'recognition service, which may send audio to its provider (such '
              'as Google) under that provider\'s privacy policy. We do not '
              'record or store your audio, only the text you save.'),
          _heading2('AI Title Suggestions'),
          _body('This optional feature is off by default. If you turn it on and '
              'tap Suggest Titles, your entry text is sent through our server to '
              'Clouflare Worker\'s AI to generate titles. Cloudflare states it '
              'does not use this content to train AI models.'),
          _heading2('Reminders'),
          _body('daily reminders are scheduled on your device. You can turn them'
              ' off in Settings.'),
          _heading2('Analytics'),
          _body('The app uses Firebase Analytics to collect usage data (e.g. '
              'screens viewed, device type). This does not identify you personally.'),
          _heading2('Data Sharing'),
          _body('We do not sell your data. It is processed by providers that '
              'help run the app: Render (hosting), Cloudflare (AI suggestions) '
              'and Google (analytics).'),
          _heading2('Data Retention and Deletion'),
          _body('Entries cannot be edited or deleted individually. We keep your '
              'data while your account is active. To delete your account and its'
              ' data, email us.'),
          _heading2('Children\'s Privacy'),
          _body('The app is not directed at children under 13. We do not'
              ' knowingly collect data from children under 13.'),
          _heading2('Contact'),
          _body('stevenaatoo@gmail.com'),
        ],
      ),
    );
  }

  Widget _buildTermsOfService() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _heading('Terms of Service'),
          _sub('Effective Date: January 1, 2027'),
          _body('By using That Shy Life, you agree to these Terms.'),
          _heading2('Eligibility'),
          _body('You must be at least 13 years old to use the app.'),
          _heading2('Your Account'),
          _body('You are responsible for keeping your credentials secure. '
              'Notify us immediately of any unauthorized access.'),
          _heading2('Acceptable Use'),
          _body('You agree not to use the app for unlawful purposes, attempt to '
              'access other users\' data, or reverse engineer the app.'),
          _heading2('Your Content'),
          _body('You own your journal entries. We only store them to provide the'
              ' service to you.'),
          _heading2('AI Suggestions'),
          _body('AI title suggestions may be inaccurate or unsuitable. You '
              'choose whether to use them.'),
          _heading2('Disclaimer'),
          _body('The app is provided "as is" without warranties. Use it at your '
              'own risk.'),
          _heading2('Governing Law'),
          _body('These Terms are governed by the laws of the United States.'),
          _heading2('Contact'),
          _body('stevenaatoo@gmail.com'),
        ],
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(text, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primary)),
  );

  Widget _heading2(String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 4),
    child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primary)),
  );

  Widget _sub(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: TextStyle(fontSize: 13, color: AppTheme.textMuted)),
  );

  Widget _body(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: TextStyle(fontSize: 15, height: 1.6, color: AppTheme.textDark)),
  );
}