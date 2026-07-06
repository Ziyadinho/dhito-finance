import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../providers/user_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toast.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _saving = false;

  final _slides = const [
    _Slide(
      icon: Icons.trending_up_rounded,
      color: Color(0xFF4A9EFF),
      title: 'Track Your Finances',
      subtitle:
          'Monitor income and expenses across all your accounts in one place.',
    ),
    _Slide(
      icon: Icons.pie_chart_outline_rounded,
      color: Color(0xFF00D09C),
      title: 'Smart Reports',
      subtitle:
          'Get weekly, monthly, and yearly summaries with category breakdowns.',
    ),
    _Slide(
      icon: Icons.savings_outlined,
      color: Color(0xFFA78BFA),
      title: 'Stay on Budget',
      subtitle:
          'Set monthly limits per category and get alerts before you overspend.',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _next() {
    if (_currentPage < _slides.length) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _finish() async {
    if (_nameController.text.trim().isEmpty) {
      AppToast.show(
        context,
        'Your name is required to continue.',
        type: AppToastType.error,
      );
      return;
    }
    setState(() => _saving = true);
    await context.read<UserProvider>().completeOnboarding(
          _nameController.text,
          _emailController.text,
        );
    if (mounted) context.go('/main');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          onPageChanged: (i) => setState(() => _currentPage = i),
          children: [
            ..._slides.map((s) => _SlidePage(slide: s, onNext: _next)),
            _FormPage(
              nameController: _nameController,
              emailController: _emailController,
              saving: _saving,
              onFinish: _finish,
            ),
          ],
        ),
      ),
    );
  }
}

class _Slide {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  const _Slide(
      {required this.icon,
      required this.color,
      required this.title,
      required this.subtitle});
}

class _SlidePage extends StatelessWidget {
  final _Slide slide;
  final VoidCallback onNext;
  const _SlidePage({required this.slide, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          const SizedBox(height: 60),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: slide.color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(slide.icon, size: 48, color: slide.color),
          ),
          const Spacer(),
          Text(
            slide.title,
            style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w700,
                color: context.appForeground),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            slide.subtitle,
            style: TextStyle(
                fontSize: 16, color: context.appMutedForeground, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onNext,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
              child: const Text('Next',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormPage extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController emailController;
  final bool saving;
  final VoidCallback onFinish;

  const _FormPage({
    required this.nameController,
    required this.emailController,
    required this.saving,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 40),
          Text('Almost done!',
              style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: context.appForeground)),
          const SizedBox(height: 8),
          Text('Tell us your name to personalise your experience.',
              style:
                  TextStyle(color: context.appMutedForeground, fontSize: 16)),
          const SizedBox(height: 40),
          TextField(
            controller: nameController,
            style: TextStyle(color: context.appForeground),
            decoration: InputDecoration(
                hintText: 'Your name',
                prefixIcon: Icon(Icons.person_outline,
                    color: context.appMutedForeground)),
            textCapitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: emailController,
            style: TextStyle(color: context.appForeground),
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
                hintText: 'Email (optional)',
                prefixIcon: Icon(Icons.mail_outline,
                    color: context.appMutedForeground)),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: saving ? null : onFinish,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.appPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 18),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
              ),
              child: Text(saving ? 'Setting up...' : 'Get Started',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
