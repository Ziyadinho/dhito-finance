import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import 'providers/user_provider.dart';
import 'screens/onboarding_screen.dart';
import 'screens/home_screen.dart';
import 'screens/transactions_screen.dart';
import 'screens/reports_screen.dart';
import 'screens/budget_screen.dart';
import 'screens/accounts_screen.dart';
import 'screens/about_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/privacy_policy_screen.dart';
import 'screens/add_transaction_screen.dart';
import 'screens/add_account_screen.dart';
import 'theme/app_theme.dart';

class FinanceMeApp extends StatefulWidget {
  const FinanceMeApp({super.key});

  @override
  State<FinanceMeApp> createState() => _FinanceMeAppState();
}

class _FinanceMeAppState extends State<FinanceMeApp>
    with WidgetsBindingObserver {
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _isUnlocked = false;
  bool _hasPromptedForCurrentLock = false;
  bool _shouldLockOnResume = false;
  String? _unlockError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _localAuth.stopAuthentication();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      if (_isAuthenticating) {
        return;
      }
      final user = context.read<UserProvider>().user;
      _shouldLockOnResume = (user?.biometricEnabled ?? false) && _isUnlocked;
      return;
    }

    if (state == AppLifecycleState.resumed) {
      if (!_shouldLockOnResume) {
        return;
      }

      _shouldLockOnResume = false;
      if (!mounted) {
        return;
      }

      setState(() {
        _isUnlocked = false;
        _hasPromptedForCurrentLock = false;
        _unlockError = null;
      });
    }
  }

  CustomTransitionPage<void> _buildPage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 240),
      reverseTransitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curve = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curve,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.035, 0),
              end: Offset.zero,
            ).animate(curve),
            child: child,
          ),
        );
      },
    );
  }

  GoRouter _buildRouter(UserProvider user) => GoRouter(
        initialLocation: '/',
        refreshListenable: user,
        redirect: (context, state) {
          if (user.isLoading) return null;
          if (!user.hasCompletedOnboarding &&
              state.matchedLocation != '/onboarding') {
            return '/onboarding';
          }
          if (user.hasCompletedOnboarding && state.matchedLocation == '/') {
            return '/main/home';
          }
          return null;
        },
        routes: [
          GoRoute(
            path: '/',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: Builder(
                builder: (context) => ColoredBox(color: context.appBackground),
              ),
            ),
          ),
          GoRoute(
            path: '/onboarding',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: const OnboardingScreen(),
            ),
          ),
          GoRoute(
            path: '/add-transaction',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: const AddTransactionScreen(),
            ),
          ),
          GoRoute(
            path: '/add-account',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: const AddAccountScreen(),
            ),
          ),
          GoRoute(
            path: '/about',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: const AboutScreen(),
            ),
          ),
          GoRoute(
            path: '/privacy-policy',
            pageBuilder: (_, state) => _buildPage(
              state: state,
              child: const PrivacyPolicyScreen(),
            ),
          ),
          ShellRoute(
            builder: (context, state, child) => _MainShell(child: child),
            routes: [
              GoRoute(
                path: '/main/home',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const HomeScreen(),
                ),
              ),
              GoRoute(
                path: '/main/transactions',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const TransactionsScreen(),
                ),
              ),
              GoRoute(
                path: '/main/reports',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const ReportsScreen(),
                ),
              ),
              GoRoute(
                path: '/main/budget',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const BudgetScreen(),
                ),
              ),
              GoRoute(
                path: '/main/accounts',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const AccountsScreen(),
                ),
              ),
              GoRoute(
                path: '/main/profile',
                pageBuilder: (_, state) => _buildPage(
                  state: state,
                  child: const ProfileScreen(),
                ),
              ),
            ],
          ),
        ],
      );

  Future<void> _ensureUnlocked(UserProvider user) async {
    if (_isAuthenticating || !mounted) return;
    if (user.isLoading ||
        !user.hasCompletedOnboarding ||
        !(user.user?.biometricEnabled ?? false)) {
      if (!_isUnlocked) {
        setState(() {
          _isUnlocked = true;
          _hasPromptedForCurrentLock = false;
          _unlockError = null;
        });
      }
      return;
    }

    _isAuthenticating = true;
    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final availableBiometrics = await _localAuth.getAvailableBiometrics();

      if (!mounted) return;
      if (!isSupported || !canCheckBiometrics || availableBiometrics.isEmpty) {
        await user.setBiometric(false);
        if (!mounted) return;
        setState(() {
          _isUnlocked = true;
          _hasPromptedForCurrentLock = false;
          _shouldLockOnResume = false;
          _unlockError = null;
        });
        return;
      }

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Unlock Dhito Financial',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );
      if (!mounted) return;
      setState(() {
        _isUnlocked = didAuthenticate;
        _shouldLockOnResume = false;
        _unlockError = didAuthenticate
            ? null
            : 'Authentication was cancelled. Tap unlock to try again.';
      });
    } on PlatformException catch (error) {
      final shouldDisableBiometric = _shouldDisableBiometricLock(error);
      if (shouldDisableBiometric) {
        await user.setBiometric(false);
      }
      if (!mounted) return;
      setState(() {
        _isUnlocked = shouldDisableBiometric;
        _shouldLockOnResume = false;
        _unlockError =
            shouldDisableBiometric ? null : _biometricUnlockErrorMessage(error);
      });
      debugPrint('Biometric unlock failed: ${error.code} ${error.message}');
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isUnlocked = false;
        _shouldLockOnResume = false;
        _unlockError = 'Biometric unlock failed. Tap unlock to try again.';
      });
      debugPrint('Biometric unlock failed: $error');
    } finally {
      _hasPromptedForCurrentLock = true;
      _isAuthenticating = false;
    }
  }

  bool _shouldDisableBiometricLock(PlatformException error) {
    return error.code == auth_error.notAvailable ||
        error.code == auth_error.notEnrolled ||
        error.code == auth_error.passcodeNotSet;
  }

  String _biometricUnlockErrorMessage(PlatformException error) {
    switch (error.code) {
      case auth_error.lockedOut:
        return 'Biometric authentication is temporarily locked. Try again later.';
      case auth_error.permanentlyLockedOut:
        return 'Biometric authentication is locked. Unlock your device with your screen lock first.';
      default:
        return 'Biometric unlock failed. Tap unlock to try again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<UserProvider>();
    final requiresBiometric = !user.isLoading &&
        user.hasCompletedOnboarding &&
        (user.user?.biometricEnabled ?? false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (!requiresBiometric) {
        if (!_isUnlocked) {
          setState(() {
            _isUnlocked = true;
            _hasPromptedForCurrentLock = false;
            _unlockError = null;
          });
        }
        return;
      }
      if (!_isUnlocked && !_hasPromptedForCurrentLock) {
        _ensureUnlocked(user);
      }
    });

    return MaterialApp.router(
      title: 'FinanceMe',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: user.themeMode,
      routerConfig: _buildRouter(user),
      debugShowCheckedModeBanner: false,
      builder: (context, child) {
        final overlayStyle = context.isDarkMode
            ? const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.light,
                statusBarBrightness: Brightness.dark,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.light,
                systemNavigationBarDividerColor: Colors.transparent,
              )
            : const SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: Brightness.dark,
                statusBarBrightness: Brightness.light,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarIconBrightness: Brightness.dark,
                systemNavigationBarDividerColor: Colors.transparent,
              );

        final content = (!requiresBiometric || _isUnlocked)
            ? (child ?? const SizedBox())
            : Scaffold(
                backgroundColor: context.appBackground,
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.fingerprint,
                            color: context.appPrimary, size: 72),
                        const SizedBox(height: 20),
                        Text(
                          'Biometric Lock',
                          style: TextStyle(
                            color: context.appForeground,
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Authenticate to open the app.',
                          style: TextStyle(
                              color: context.appMutedForeground, fontSize: 15),
                          textAlign: TextAlign.center,
                        ),
                        if (_unlockError != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            _unlockError!,
                            style: TextStyle(
                                color: context.appExpense, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ],
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isAuthenticating
                              ? null
                              : () {
                                  setState(() {
                                    _hasPromptedForCurrentLock = false;
                                    _unlockError = null;
                                  });
                                  _ensureUnlocked(user);
                                },
                          child: const Text('Unlock'),
                        ),
                      ],
                    ),
                  ),
                ),
              );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle,
          child: content,
        );
      },
    );
  }
}

final _tabs = [
  const _Tab(label: 'Home', icon: Icons.home_outlined, route: '/main/home'),
  const _Tab(
      label: 'Transactions',
      icon: Icons.list_alt_outlined,
      route: '/main/transactions'),
  const _Tab(
      label: 'Reports', icon: Icons.bar_chart_rounded, route: '/main/reports'),
  const _Tab(
      label: 'Budget',
      icon: Icons.track_changes_rounded,
      route: '/main/budget'),
  const _Tab(
      label: 'Accounts',
      icon: Icons.account_balance_wallet_outlined,
      route: '/main/accounts'),
  const _Tab(
      label: 'Profile', icon: Icons.person_outline, route: '/main/profile'),
];

class _Tab {
  final String label;
  final IconData icon;
  final String route;
  const _Tab({required this.label, required this.icon, required this.route});
}

class _MainShell extends StatelessWidget {
  final Widget child;
  const _MainShell({required this.child});

  int _currentIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    final idx = _tabs.indexWhere((t) => t.route == loc);
    return idx < 0 ? 0 : idx;
  }

  @override
  Widget build(BuildContext context) {
    final idx = _currentIndex(context);
    return Scaffold(
      body: child,
      bottomNavigationBar: _AppDock(
        currentIndex: idx,
        onTabSelected: (i) => context.go(_tabs[i].route),
        onAddTransaction: () => context.push('/add-transaction'),
      ),
    );
  }
}

class _AppDock extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onAddTransaction;

  const _AppDock({
    required this.currentIndex,
    required this.onTabSelected,
    required this.onAddTransaction,
  });

  @override
  Widget build(BuildContext context) {
    const leftIndexes = [0, 3];
    const rightIndexes = [1, 4];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      child: SizedBox(
        height: 86,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  color: context.appCard,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: context.appBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: context.isDarkMode ? 0.26 : 0.10,
                      ),
                      blurRadius: 26,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 14,
              right: 14,
              bottom: 7,
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final index in leftIndexes)
                          _DockTabButton(
                            tab: _tabs[index],
                            selected: currentIndex == index,
                            onTap: () => onTabSelected(index),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 76),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        for (final index in rightIndexes)
                          _DockTabButton(
                            tab: _tabs[index],
                            selected: currentIndex == index,
                            onTap: () => onTabSelected(index),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _DockCenterAction(onTap: onAddTransaction),
          ],
        ),
      ),
    );
  }
}

class _DockTabButton extends StatelessWidget {
  final _Tab tab;
  final bool selected;
  final VoidCallback onTap;

  const _DockTabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = selected ? context.appPrimary : context.appMutedForeground;

    return Tooltip(
      message: tab.label,
      child: Semantics(
        button: true,
        selected: selected,
        label: tab.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 56,
            height: 52,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: 30,
                  height: 28,
                  decoration: BoxDecoration(
                    color: selected
                        ? context.appPrimary.withValues(
                            alpha: context.isDarkMode ? 0.20 : 0.12,
                          )
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    tab.icon,
                    size: selected ? 18 : 17,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                SizedBox(
                  width: 54,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.label,
                      maxLines: 1,
                      style: TextStyle(
                        color: color,
                        fontSize: 8.5,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DockCenterAction extends StatelessWidget {
  final VoidCallback onTap;

  const _DockCenterAction({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Add transaction',
      child: Semantics(
        button: true,
        label: 'Add transaction',
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: Ink(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: context.primaryPanelGradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: const Icon(
                Icons.add_rounded,
                color: Colors.white,
                size: 34,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
