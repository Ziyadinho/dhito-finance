import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      appBar: AppBar(
        title: const Text('Privacy Policy'),
        backgroundColor: context.appBackground,
      ),
      body: const SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _PolicyHero(),
            SizedBox(height: 24),
            _PolicySection(
              title: '1. Data We Store',
              body:
                  'Dhito App stores your finance records such as accounts, transactions, budgets, reminder preferences, and profile settings directly on your device so the app can function properly.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '2. Personal Information',
              body:
                  'The app may store basic profile details you enter, such as your name and email address, only for personalization inside the application experience.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '3. Local Storage',
              body:
                  'Your data is primarily stored locally on your device. This means your records remain under your control on the device unless you choose to export, share, or back them up through external tools.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '4. Notifications',
              body:
                  'If you enable reminders, the app uses notification permission only to send you daily reminder messages at the time you selected. The app does not use this permission for unrelated messaging.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '5. Biometric Protection',
              body:
                  'If you enable biometric lock, the app relies on your device biometric system for authentication. Biometric data itself is not collected or stored by the app.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '6. Data Sharing',
              body:
                  'Dhito App does not intentionally sell your personal information. The app is designed to minimize unnecessary data exposure and keep financial information private to the user.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '7. Data Control',
              body:
                  'You can clear your stored data at any time from the Settings page. Clearing data permanently removes stored transactions, accounts, and related information from the app on the device.',
            ),
            SizedBox(height: 16),
            _PolicySection(
              title: '8. Policy Updates',
              body:
                  'This privacy policy may be updated as the app evolves. Future changes should continue to reflect the same goal of transparency, simplicity, and respect for user privacy.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PolicyHero extends StatelessWidget {
  const _PolicyHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: context.appPrimary,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            'Your privacy matters.',
            style: TextStyle(
              color: context.appForeground,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'This page explains what information Dhito App uses, how it is handled, and how the app protects your finance experience.',
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 14,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String title;
  final String body;

  const _PolicySection({
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.appCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.appForeground,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            body,
            style: TextStyle(
              color: context.appMutedForeground,
              fontSize: 14,
              height: 1.55,
            ),
          ),
        ],
      ),
    );
  }
}
