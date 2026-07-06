import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:provider/provider.dart';
import '../providers/finance_provider.dart';
import '../providers/user_provider.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../models/user_profile.dart';
import '../utils/formatters.dart';
import '../widgets/app_toast.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _showAuthDialog(
    BuildContext context,
    UserProvider userProv, {
    required bool isSignUp,
  }) async {
    final nameController =
        TextEditingController(text: userProv.user?.name ?? '');
    final emailController =
        TextEditingController(text: userProv.user?.email ?? '');
    final passwordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool submitting = false;

    await showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: context.appCard,
          title: Text(
            isSignUp ? 'Create Cloud Account' : 'Sign In',
            style: TextStyle(color: context.appForeground),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isSignUp) ...[
                TextField(
                  controller: nameController,
                  textCapitalization: TextCapitalization.words,
                  style: TextStyle(color: context.appForeground),
                  decoration: InputDecoration(
                    hintText: 'Your name',
                    prefixIcon: Icon(Icons.person_outline,
                        color: context.appMutedForeground),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: context.appForeground),
                decoration: InputDecoration(
                  hintText: 'Email address',
                  prefixIcon: Icon(Icons.mail_outline,
                      color: context.appMutedForeground),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: passwordController,
                obscureText: true,
                style: TextStyle(color: context.appForeground),
                decoration: InputDecoration(
                  hintText: 'Password',
                  prefixIcon: Icon(Icons.lock_outline,
                      color: context.appMutedForeground),
                ),
              ),
              if (isSignUp) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPasswordController,
                  obscureText: true,
                  style: TextStyle(color: context.appForeground),
                  decoration: InputDecoration(
                    hintText: 'Confirm password',
                    prefixIcon: Icon(Icons.verified_user_outlined,
                        color: context.appMutedForeground),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: submitting
                  ? null
                  : () async {
                      final name = nameController.text.trim();
                      final email = emailController.text.trim();
                      final password = passwordController.text;
                      if (email.isEmpty || password.isEmpty) {
                        AppToast.show(
                          context,
                          'Email and password are required.',
                          type: AppToastType.error,
                        );
                        return;
                      }
                      if (isSignUp && name.isEmpty) {
                        AppToast.show(
                          context,
                          'Your name is required.',
                          type: AppToastType.error,
                        );
                        return;
                      }
                      if (isSignUp &&
                          password != confirmPasswordController.text) {
                        AppToast.show(
                          context,
                          'Passwords do not match.',
                          type: AppToastType.error,
                        );
                        return;
                      }
                      if (password.length < 6) {
                        AppToast.show(
                          context,
                          'Password must be at least 6 characters.',
                          type: AppToastType.error,
                        );
                        return;
                      }

                      setDialogState(() => submitting = true);
                      try {
                        if (isSignUp) {
                          await userProv.signUpWithEmailPassword(
                            name: name,
                            email: email,
                            password: password,
                          );
                        } else {
                          await userProv.signInWithEmailPassword(
                            email: email,
                            password: password,
                          );
                        }
                        if (!context.mounted) return;
                        AppToast.show(
                          context,
                          isSignUp
                              ? 'Cloud account created. Sync will start automatically.'
                              : 'Signed in. Sync will start automatically.',
                          type: AppToastType.success,
                        );
                        Navigator.pop(dialogContext);
                      } on FirebaseAuthException catch (error) {
                        if (!context.mounted) return;
                        AppToast.show(
                          context,
                          _authErrorMessage(error),
                          type: AppToastType.error,
                        );
                        setDialogState(() => submitting = false);
                      } catch (error) {
                        if (!context.mounted) return;
                        AppToast.show(
                          context,
                          '$error',
                          type: AppToastType.error,
                        );
                        setDialogState(() => submitting = false);
                      }
                    },
              child: Text(submitting
                  ? 'Please wait...'
                  : (isSignUp ? 'Create' : 'Sign In')),
            ),
          ],
        ),
      ),
    );
  }

  String _authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'weak-password':
        return 'Choose a stronger password.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return error.message ?? 'Authentication failed.';
    }
  }

  Future<void> _toggleBiometric(
      BuildContext context, UserProvider userProv, bool enabled) async {
    if (!enabled) {
      await userProv.setBiometric(false);
      return;
    }

    final localAuth = LocalAuthentication();

    try {
      final isSupported = await localAuth.isDeviceSupported();
      if (!context.mounted) return;
      final canCheckBiometrics = await localAuth.canCheckBiometrics;
      if (!context.mounted) return;
      if (!isSupported || !canCheckBiometrics) {
        AppToast.show(
          context,
          'Biometric authentication is not available on this device.',
          type: AppToastType.error,
        );
        return;
      }

      final availableBiometrics = await localAuth.getAvailableBiometrics();
      if (!context.mounted) return;
      if (availableBiometrics.isEmpty) {
        AppToast.show(
          context,
          'No biometric credentials are enrolled on this device.',
          type: AppToastType.warning,
        );
        return;
      }

      final didAuthenticate = await localAuth.authenticate(
        localizedReason: 'Enable biometric lock for Dhito Financial',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (!context.mounted) return;
      if (!didAuthenticate) {
        AppToast.show(
          context,
          'Biometric setup was cancelled.',
          type: AppToastType.info,
        );
        return;
      }

      await userProv.setBiometric(true);
      if (!context.mounted) return;
      AppToast.show(
        context,
        'Biometric lock enabled.',
        type: AppToastType.success,
      );
    } on PlatformException catch (error) {
      if (!context.mounted) return;
      debugPrint('Biometric setup failed: ${error.code} ${error.message}');
      AppToast.show(
        context,
        _biometricErrorMessage(error),
        type: AppToastType.error,
      );
    } catch (error) {
      if (!context.mounted) return;
      debugPrint('Biometric setup failed: $error');
      AppToast.show(
        context,
        'Biometric setup failed. Please try again.',
        type: AppToastType.error,
      );
    }
  }

  String _biometricErrorMessage(PlatformException error) {
    switch (error.code) {
      case auth_error.notAvailable:
        return 'Biometric authentication is not available on this device.';
      case auth_error.notEnrolled:
        return 'No biometric credentials are enrolled on this device.';
      case auth_error.passcodeNotSet:
        return 'Set a device screen lock before enabling biometric lock.';
      case auth_error.lockedOut:
        return 'Biometric authentication is temporarily locked. Try again later.';
      case auth_error.permanentlyLockedOut:
        return 'Biometric authentication is locked. Unlock your device with your screen lock first.';
      default:
        return 'Biometric setup failed. Please try again.';
    }
  }

  Future<void> _toggleNotifications(
    BuildContext context,
    UserProvider userProv,
    UserProfile user,
    bool enabled,
  ) async {
    if (!enabled) {
      try {
        await userProv.setNotifications(
            false, user.reminderHour, user.reminderMinute);
      } catch (error) {
        if (!context.mounted) return;
        debugPrint('Daily reminder disable failed: $error');
        AppToast.show(
          context,
          'Daily reminder could not be turned off. Please try again.',
          type: AppToastType.error,
        );
        return;
      }

      if (!context.mounted) return;
      AppToast.show(
        context,
        'Daily reminder turned off.',
        type: AppToastType.info,
      );
      return;
    }

    final granted = await NotificationService.requestPermission();
    if (!context.mounted) return;
    if (!granted) {
      AppToast.show(
        context,
        'Notification permission is required for daily reminders.',
        type: AppToastType.error,
      );
      return;
    }

    if (!context.mounted) {
      return;
    }

    final pickedTime = await _showReminderTimePicker(context, user);

    if (!context.mounted) {
      return;
    }

    if (pickedTime == null) {
      AppToast.show(
        context,
        'Reminder setup was cancelled.',
        type: AppToastType.info,
      );
      return;
    }

    try {
      await userProv.setNotifications(true, pickedTime.hour, pickedTime.minute);
    } catch (error) {
      if (!context.mounted) return;
      debugPrint('Daily reminder setup failed: $error');
      AppToast.show(
        context,
        'Daily reminder could not be scheduled. Please try again.',
        type: AppToastType.error,
      );
      return;
    }

    if (!context.mounted) return;
    final nextReminder = _nextReminderMessage(
      pickedTime.hour,
      pickedTime.minute,
    );
    AppToast.show(
      context,
      'Daily reminder enabled. $nextReminder.',
      type: AppToastType.success,
    );
  }

  Future<void> _pickReminderTime(
    BuildContext context,
    UserProvider userProv,
    UserProfile user,
  ) async {
    final pickedTime = await _showReminderTimePicker(context, user);

    if (pickedTime == null) {
      return;
    }
    if (!context.mounted) return;

    try {
      await userProv.setNotifications(true, pickedTime.hour, pickedTime.minute);
    } catch (error) {
      if (!context.mounted) return;
      debugPrint('Daily reminder update failed: $error');
      AppToast.show(
        context,
        'Daily reminder could not be updated. Please try again.',
        type: AppToastType.error,
      );
      return;
    }

    if (!context.mounted) return;
    final nextReminder = _nextReminderMessage(
      pickedTime.hour,
      pickedTime.minute,
    );
    AppToast.show(
      context,
      'Daily reminder updated. $nextReminder.',
      type: AppToastType.success,
    );
  }

  Future<void> _sendTestNotification(BuildContext context) async {
    final granted = await NotificationService.requestPermission();
    if (!context.mounted) return;
    if (!granted) {
      AppToast.show(
        context,
        'Notification permission is required first.',
        type: AppToastType.error,
      );
      return;
    }

    try {
      await NotificationService.showTestReminder();
    } catch (error) {
      if (!context.mounted) return;
      debugPrint('Test notification failed: $error');
      AppToast.show(
        context,
        'Test notification could not be sent. Check system notification settings.',
        type: AppToastType.error,
      );
      return;
    }

    if (!context.mounted) return;
    AppToast.show(
      context,
      'Test notification sent. Check the notification shade.',
      type: AppToastType.success,
    );
  }

  String _reminderSubtitle(UserProfile user) {
    return _nextReminderMessage(user.reminderHour, user.reminderMinute);
  }

  String _nextReminderMessage(int hour, int minute) {
    final nextReminder = NotificationService.nextDailyReminderDateTime(
      hour: hour,
      minute: minute,
    );
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final dayLabel = DateUtils.isSameDay(nextReminder, now)
        ? 'Today'
        : DateUtils.isSameDay(nextReminder, tomorrow)
            ? 'Tomorrow'
            : formatDate(nextReminder);

    return 'Next reminder: $dayLabel at ${formatTime(nextReminder.hour, nextReminder.minute)}';
  }

  Future<TimeOfDay?> _showReminderTimePicker(
    BuildContext context,
    UserProfile user,
  ) {
    return showModalBottomSheet<TimeOfDay>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (_) => _ReminderTimeSheet(
        initialTime: TimeOfDay(
          hour: user.reminderHour,
          minute: user.reminderMinute,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userProv = context.watch<UserProvider>();
    final user = userProv.user;
    if (user == null) return const SizedBox();

    return Scaffold(
      backgroundColor: context.appBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          child: Column(
            children: [
              // Avatar
              const SizedBox(height: 12),
              CircleAvatar(
                radius: 44,
                backgroundColor: context.appPrimary.withValues(alpha: 0.15),
                child: Text(user.avatarLetter,
                    style: TextStyle(
                        color: context.appPrimary,
                        fontSize: 36,
                        fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
              Text(user.name,
                  style: TextStyle(
                      color: context.appForeground,
                      fontSize: 22,
                      fontWeight: FontWeight.w600)),
              if (user.email.isNotEmpty)
                Text(user.email,
                    style: TextStyle(
                        color: context.appMutedForeground, fontSize: 14)),
              const SizedBox(height: 28),

              _Section('CLOUD ACCOUNT', [
                if (!userProv.canUseCloud)
                  _InfoTile(
                    icon: Icons.cloud_off_outlined,
                    title: 'Cloud sync is not configured in this build.',
                    subtitle:
                        'The app is still running local-only on this device.',
                    color: context.appMutedForeground,
                  )
                else if (!userProv.isSignedIn)
                  _CloudAuthActions(
                    onSignUp: () =>
                        _showAuthDialog(context, userProv, isSignUp: true),
                    onSignIn: () =>
                        _showAuthDialog(context, userProv, isSignUp: false),
                    busy: userProv.isAuthBusy,
                  )
                else if (!userProv.isCloudSyncEnabled)
                  _InfoTile(
                    icon: Icons.cloud_sync_outlined,
                    title: userProv.cloudSyncError == null
                        ? 'Cloud account signed in. Sync is starting.'
                        : 'Cloud account signed in. Sync is paused.',
                    subtitle: userProv.cloudSyncError ??
                        'Your local data remains available while cloud sync connects.',
                    color: userProv.cloudSyncError == null
                        ? context.appPrimary
                        : context.appWarning,
                  )
                else
                  _CloudStatusCard(
                    email: userProv.accountEmail,
                    busy: userProv.isAuthBusy,
                    onSignOut: () async {
                      await userProv.signOut();
                      if (!context.mounted) return;
                      AppToast.show(
                        context,
                        'Signed out. Your last synced data remains on this device.',
                        type: AppToastType.info,
                      );
                    },
                  ),
              ]),

              _Section('SECURITY', [
                _RowItem(
                  icon: Icons.fingerprint,
                  label: 'Biometric Lock',
                  subtitle: 'Requires device biometrics',
                  iconColor: context.appPrimary,
                  trailing: Switch(
                    value: user.biometricEnabled,
                    onChanged: (v) => _toggleBiometric(context, userProv, v),
                    activeThumbColor: context.appPrimary,
                  ),
                ),
              ]),

              _Section('NOTIFICATIONS', [
                _RowItem(
                  icon: Icons.notifications_outlined,
                  label: 'Daily Reminder',
                  subtitle: user.notificationsEnabled
                      ? _reminderSubtitle(user)
                      : 'Get a daily nudge to log transactions',
                  iconColor: context.appWarning,
                  trailing: Switch(
                    value: user.notificationsEnabled,
                    onChanged: (v) =>
                        _toggleNotifications(context, userProv, user, v),
                    activeThumbColor: context.appWarning,
                  ),
                  onTap: user.notificationsEnabled
                      ? () => _pickReminderTime(context, userProv, user)
                      : null,
                ),
                if (user.notificationsEnabled)
                  _RowItem(
                    icon: Icons.notification_add_outlined,
                    label: 'Send Test Notification',
                    subtitle: 'Checks alerts immediately',
                    iconColor: context.appWarning,
                    trailing: Icon(Icons.chevron_right,
                        color: context.appMutedForeground),
                    onTap: () => _sendTestNotification(context),
                  ),
              ]),

              _Section('PREFERENCES', [
                _RowItem(
                  icon: Icons.brightness_6_outlined,
                  label: 'Appearance',
                  subtitle: themeModeLabels[user.themeMode] ?? 'System Default',
                  iconColor: context.appPrimary,
                  trailing: Icon(Icons.chevron_right,
                      color: context.appMutedForeground),
                  onTap: () => _showThemeModePicker(
                    context,
                    userProv,
                    user.themeMode,
                  ),
                ),
                _RowItem(
                  icon: Icons.attach_money,
                  label: 'Currency',
                  subtitle: currencyLabels[user.currency] ?? user.currency,
                  iconColor: context.appIncome,
                  trailing: Icon(Icons.chevron_right,
                      color: context.appMutedForeground),
                  onTap: () =>
                      _showCurrencyPicker(context, userProv, user.currency),
                ),
              ]),

              _Section('SUPPORT', [
                _RowItem(
                  icon: Icons.info_outline,
                  label: 'About Dhito App',
                  subtitle: 'Version 1.1.0 and developer details',
                  iconColor: context.appPrimary,
                  trailing: Icon(
                    Icons.chevron_right,
                    color: context.appMutedForeground,
                  ),
                  onTap: () => context.push('/about'),
                ),
                _RowItem(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  subtitle: 'How your data is handled in this app',
                  iconColor: context.appIncome,
                  trailing: Icon(
                    Icons.chevron_right,
                    color: context.appMutedForeground,
                  ),
                  onTap: () => context.push('/privacy-policy'),
                ),
              ]),

              _Section('DATA', [
                _RowItem(
                  icon: Icons.delete_outline,
                  label: 'Clear All Data',
                  subtitle: 'Permanently delete all transactions',
                  iconColor: context.appExpense,
                  destructive: true,
                  onTap: () => _confirmClear(context),
                ),
              ]),

              const SizedBox(height: 8),
              Text(
                'Dhito App v1.1.0 · All data stored locally',
                style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCurrencyPicker(
      BuildContext context, UserProvider userProv, String current) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.appCard,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Select Currency',
                  style: TextStyle(
                      color: context.appForeground,
                      fontWeight: FontWeight.w600,
                      fontSize: 16))),
          ...supportedCurrencies.map((c) => ListTile(
                title: Text(currencyLabels[c] ?? c,
                    style: TextStyle(
                        color: c == current
                            ? context.appPrimary
                            : context.appForeground)),
                trailing: c == current
                    ? Icon(Icons.check, color: context.appPrimary)
                    : null,
                onTap: () async {
                  await userProv.setCurrency(c);
                  if (!context.mounted) return;
                  AppToast.show(
                    context,
                    'Currency updated to ${currencyLabels[c] ?? c}.',
                    type: AppToastType.success,
                  );
                  if (ctx.mounted) {
                    Navigator.pop(ctx);
                  }
                },
              )),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _showThemeModePicker(
    BuildContext context,
    UserProvider userProv,
    String current,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.appCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Choose Appearance',
              style: TextStyle(
                color: context.appForeground,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
          ...themeModeLabels.entries.map(
            (entry) => ListTile(
              title: Text(
                entry.value,
                style: TextStyle(
                  color: entry.key == current
                      ? context.appPrimary
                      : context.appForeground,
                ),
              ),
              trailing: entry.key == current
                  ? Icon(Icons.check, color: context.appPrimary)
                  : null,
              onTap: () async {
                await userProv.setThemeMode(entry.key);
                if (!context.mounted) return;
                AppToast.show(
                  context,
                  'Appearance updated to ${entry.value}.',
                  type: AppToastType.success,
                );
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                }
              },
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  void _confirmClear(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.appCard,
        title: Text('Clear All Data',
            style: TextStyle(color: context.appForeground)),
        content: Text(
            'This will permanently delete all transactions and accounts. This cannot be undone.',
            style: TextStyle(color: context.appMutedForeground)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await context.read<FinanceProvider>().clearAllData();
              if (!context.mounted) return;
              AppToast.show(
                context,
                'All data cleared successfully.',
                type: AppToastType.success,
              );
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
            },
            child: Text('Delete Everything',
                style: TextStyle(color: context.appExpense)),
          ),
        ],
      ),
    );
  }
}

class _ReminderTimeSheet extends StatefulWidget {
  final TimeOfDay initialTime;

  const _ReminderTimeSheet({required this.initialTime});

  @override
  State<_ReminderTimeSheet> createState() => _ReminderTimeSheetState();
}

class _ReminderTimeSheetState extends State<_ReminderTimeSheet> {
  late int _hour;
  late int _minute;
  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _hour = widget.initialTime.hour;
    _minute = widget.initialTime.minute;
    _hourController = FixedExtentScrollController(initialItem: _hour);
    _minuteController = FixedExtentScrollController(initialItem: _minute);
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Material(
          color: context.appCard,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: context.appBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: context.appWarning.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.notifications_active_outlined,
                        color: context.appWarning,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Reminder',
                            style: TextStyle(
                              color: context.appForeground,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatTime(_hour, _minute),
                            style: TextStyle(
                              color: context.appMutedForeground,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Container(
                  height: 174,
                  decoration: BoxDecoration(
                    color: context.appCardAlt.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: context.appBorder),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _TimeWheel(
                          controller: _hourController,
                          itemCount: 24,
                          selectedValue: _hour,
                          onSelectedItemChanged: (value) {
                            setState(() => _hour = value);
                          },
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 112,
                        color: context.appBorder,
                      ),
                      Expanded(
                        child: _TimeWheel(
                          controller: _minuteController,
                          itemCount: 60,
                          selectedValue: _minute,
                          onSelectedItemChanged: (value) {
                            setState(() => _minute = value);
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: context.appMutedForeground,
                          side: BorderSide(color: context.appBorder),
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
                        onPressed: () => Navigator.pop(
                          context,
                          TimeOfDay(hour: _hour, minute: _minute),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.appPrimary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Set Time'),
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
}

class _TimeWheel extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedValue;
  final ValueChanged<int> onSelectedItemChanged;

  const _TimeWheel({
    required this.controller,
    required this.itemCount,
    required this.selectedValue,
    required this.onSelectedItemChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 42,
          margin: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: context.appPrimary.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        ListWheelScrollView.useDelegate(
          controller: controller,
          itemExtent: 42,
          diameterRatio: 1.35,
          perspective: 0.004,
          physics: const FixedExtentScrollPhysics(),
          onSelectedItemChanged: onSelectedItemChanged,
          childDelegate: ListWheelChildBuilderDelegate(
            childCount: itemCount,
            builder: (context, index) {
              final isSelected = selectedValue == index;
              return Center(
                child: Text(
                  index.toString().padLeft(2, '0'),
                  style: TextStyle(
                    color: isSelected
                        ? context.appPrimary
                        : context.appMutedForeground,
                    fontSize: isSelected ? 24 : 18,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section(this.title, this.children);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
              padding: const EdgeInsets.only(bottom: 8, top: 4),
              child: Text(title,
                  style: TextStyle(
                      color: context.isDarkMode
                          ? context.appMutedForeground
                          : context.appPrimary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1))),
          Container(
            decoration: BoxDecoration(
              color: context.appCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.appBorder),
              boxShadow: context.appCardShadow,
            ),
            child: Column(children: children),
          ),
          const SizedBox(height: 20),
        ],
      );
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: context.isDarkMode ? 0.15 : 0.18),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        title: Text(
          title,
          style: TextStyle(
              color: context.appForeground,
              fontWeight: FontWeight.w700,
              fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: context.appMutedForeground, fontSize: 12),
        ),
      );
}

class _CloudAuthActions extends StatelessWidget {
  final VoidCallback onSignUp;
  final VoidCallback onSignIn;
  final bool busy;

  const _CloudAuthActions({
    required this.onSignUp,
    required this.onSignIn,
    required this.busy,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create an account to keep using the app offline on this phone and sync everything automatically when internet is available.',
              style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 12,
                  height: 1.45),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : onSignIn,
                    child: const Text('Sign In'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: busy ? null : onSignUp,
                    child: const Text('Sign Up'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}

class _CloudStatusCard extends StatelessWidget {
  final String email;
  final bool busy;
  final Future<void> Function() onSignOut;

  const _CloudStatusCard({
    required this.email,
    required this.busy,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.appPrimary.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.cloud_done_outlined,
                      color: context.appPrimary, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Sync is active',
                        style: TextStyle(
                            color: context.appForeground,
                            fontWeight: FontWeight.w600,
                            fontSize: 15),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        email,
                        style: TextStyle(
                            color: context.appMutedForeground, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Transactions, accounts, budgets, categories, and profile settings sync automatically. Offline changes are queued and uploaded later.',
              style: TextStyle(
                  color: context.appMutedForeground,
                  fontSize: 12,
                  height: 1.45),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: busy ? null : onSignOut,
                child: const Text('Sign Out'),
              ),
            ),
          ],
        ),
      );
}

class _RowItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  const _RowItem(
      {required this.icon,
      required this.label,
      required this.subtitle,
      required this.iconColor,
      this.trailing,
      this.onTap,
      this.destructive = false});

  @override
  Widget build(BuildContext context) => ListTile(
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: (destructive ? context.appExpense : iconColor)
                  .withValues(alpha: context.isDarkMode ? 0.15 : 0.18),
              borderRadius: BorderRadius.circular(10)),
          child: Icon(icon,
              color: destructive ? context.appExpense : iconColor, size: 18),
        ),
        title: Text(label,
            style: TextStyle(
                color: destructive ? context.appExpense : context.appForeground,
                fontWeight: FontWeight.w700,
                fontSize: 15)),
        subtitle: Text(subtitle,
            style: TextStyle(color: context.appMutedForeground, fontSize: 12)),
        trailing: trailing,
        onTap: onTap,
      );
}
