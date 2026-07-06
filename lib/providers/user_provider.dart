import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';
import '../services/cloud_store.dart';
import '../services/notification_service.dart';

const _userKey = 'finance_user_v1';

class UserProvider extends ChangeNotifier {
  final bool _firebaseAvailable;
  UserProfile? _user;
  bool _isLoading = true;
  bool _isAuthBusy = false;
  bool _cloudSyncReady = false;
  String? _cloudSyncError;
  User? _authUser;
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>?
      _profileSubscription;

  UserProfile? get user => _user;
  bool get isLoading => _isLoading;
  bool get canUseCloud => _firebaseAvailable;
  bool get isSignedIn => _authUser != null;
  bool get isCloudSyncEnabled =>
      _firebaseAvailable && _authUser != null && _cloudSyncReady;
  bool get isAuthBusy => _isAuthBusy;
  String? get cloudSyncError => _cloudSyncError;
  String? get uid => _authUser?.uid;
  String get accountEmail => _authUser?.email ?? _user?.email ?? '';
  bool get hasCompletedOnboarding => _user?.hasCompletedOnboarding ?? false;
  ThemeMode get themeMode {
    final mode = _user?.themeMode ?? 'system';
    switch (mode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  UserProvider({required bool firebaseAvailable})
      : _firebaseAvailable = firebaseAvailable {
    _load();
    if (_firebaseAvailable) {
      _authSubscription = FirebaseAuth.instance.authStateChanges().listen(
        (firebaseUser) {
          unawaited(
            _handleAuthStateChanged(firebaseUser).catchError(
              (Object error, StackTrace stackTrace) {
                _markCloudSyncFailed(
                  error,
                  'Firebase auth state handling failed',
                );
              },
            ),
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          _markCloudSyncFailed(error, 'Firebase auth state stream failed');
        },
      );
    }
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);
    if (raw != null) {
      try {
        _user = UserProfile.fromJsonString(raw);
      } catch (_) {
        _user = null;
        await prefs.remove(_userKey);
      }
    }
    _isLoading = false;
    notifyListeners();
    _syncNotificationScheduleInBackground();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }

  Future<void> _save() async {
    if (_user == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, _user!.toJsonString());
  }

  Future<void> _handleAuthStateChanged(User? firebaseUser) async {
    _authUser = firebaseUser;
    _cloudSyncReady = false;
    await _profileSubscription?.cancel();
    _profileSubscription = null;

    if (!_firebaseAvailable || firebaseUser == null) {
      _cloudSyncError = null;
      notifyListeners();
      return;
    }

    try {
      final ref = CloudStore.profileDoc(firebaseUser.uid);
      final snapshot = await ref.get();

      if (!snapshot.exists) {
        final seedProfile = (_user ??
                UserProfile(
                  name: firebaseUser.displayName?.trim() ?? '',
                  email: firebaseUser.email ?? '',
                  hasCompletedOnboarding: true,
                ))
            .copyWith(email: firebaseUser.email ?? _user?.email ?? '');
        _user = seedProfile;
        await ref.set(seedProfile.toJson());
        await _save();
      } else {
        final remoteProfile = UserProfile.fromJson(snapshot.data()!);
        _user = remoteProfile.copyWith(
          email: firebaseUser.email ?? remoteProfile.email,
        );
        await _save();
      }

      _cloudSyncReady = true;
      _cloudSyncError = null;
      _profileSubscription = ref.snapshots().listen(
        (doc) async {
          final data = doc.data();
          if (data == null) {
            return;
          }
          final remoteProfile = UserProfile.fromJson(data);
          _user = remoteProfile.copyWith(
            email: _authUser?.email ?? remoteProfile.email,
          );
          await _save();
          _syncNotificationScheduleInBackground();
          notifyListeners();
        },
        onError: (Object error, StackTrace stackTrace) {
          _markCloudSyncFailed(error, 'Profile subscription failed');
        },
      );
    } catch (error) {
      _markCloudSyncFailed(error, 'Profile sync failed');
    } finally {
      _syncNotificationScheduleInBackground();
      notifyListeners();
    }
  }

  Future<void> _persistProfile() async {
    await _save();
    if (isCloudSyncEnabled && _user != null && uid != null) {
      try {
        await CloudStore.profileDoc(uid!).set(_user!.toJson());
        _cloudSyncError = null;
      } catch (error) {
        _markCloudSyncFailed(error, 'Profile write failed');
      }
    }
  }

  void _markCloudSyncFailed(Object error, String context) {
    _cloudSyncReady = false;
    _cloudSyncError = _cloudErrorMessage(error);
    debugPrint('$context: $error');
    notifyListeners();
  }

  String _cloudErrorMessage(Object error) {
    if (error is FirebaseException) {
      switch (error.code) {
        case 'permission-denied':
          return 'Cloud sync is blocked by Firestore security rules.';
        case 'unavailable':
          return 'Cloud sync is temporarily unavailable.';
        case 'network-request-failed':
          return 'Cloud sync is waiting for a network connection.';
      }
      return error.message ?? 'Cloud sync failed.';
    }
    return 'Cloud sync failed.';
  }

  Future<void> completeOnboarding(String name, String email) async {
    _user = UserProfile(
      name: name.trim(),
      email: email.trim(),
      hasCompletedOnboarding: true,
    );
    notifyListeners();
    await _persistProfile();
  }

  Future<void> updateUser(UserProfile updated) async {
    _user = updated;
    notifyListeners();
    await _persistProfile();
  }

  Future<void> setBiometric(bool enabled) async {
    if (_user == null) return;
    _user = _user!.copyWith(biometricEnabled: enabled);
    notifyListeners();
    await _persistProfile();
  }

  Future<void> setNotifications(bool enabled, int hour, int minute) async {
    if (_user == null) return;
    if (enabled) {
      await NotificationService.scheduleDailyReminder(
        hour: hour,
        minute: minute,
      );
    } else {
      await NotificationService.cancelDailyReminder();
    }

    _user = _user!.copyWith(
      notificationsEnabled: enabled,
      reminderHour: hour,
      reminderMinute: minute,
    );
    notifyListeners();
    await _persistProfile();
  }

  void _syncNotificationScheduleInBackground() {
    final user = _user;
    if (user == null) return;

    unawaited(
      _syncNotificationSchedule(user).catchError((Object error) {
        debugPrint('Notification schedule sync failed: $error');
      }),
    );
  }

  Future<void> _syncNotificationSchedule(UserProfile user) async {
    if (user.notificationsEnabled) {
      await NotificationService.scheduleDailyReminder(
        hour: user.reminderHour,
        minute: user.reminderMinute,
      );
    } else {
      await NotificationService.cancelDailyReminder();
    }
  }

  Future<void> setCurrency(String currency) async {
    if (_user == null) return;
    _user = _user!.copyWith(currency: currency);
    notifyListeners();
    await _persistProfile();
  }

  Future<void> setThemeMode(String themeMode) async {
    if (_user == null) return;
    _user = _user!.copyWith(themeMode: themeMode);
    notifyListeners();
    await _persistProfile();
  }

  Future<void> signUpWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_firebaseAvailable) {
      throw StateError('Firebase is not configured for this build.');
    }

    _isAuthBusy = true;
    notifyListeners();
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final trimmedName = name.trim();
      if (_user != null) {
        _user = _user!.copyWith(
          name: trimmedName.isEmpty ? _user!.name : trimmedName,
          email: email.trim(),
          hasCompletedOnboarding: true,
        );
      } else {
        _user = UserProfile(
          name: trimmedName,
          email: email.trim(),
          hasCompletedOnboarding: true,
        );
      }
      await _persistProfile();
      if ((_user?.name ?? '').isNotEmpty) {
        await FirebaseAuth.instance.currentUser?.updateDisplayName(_user!.name);
      }
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (!_firebaseAvailable) {
      throw StateError('Firebase is not configured for this build.');
    }

    _isAuthBusy = true;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (_user != null && _user!.email.trim().isEmpty) {
        _user = _user!.copyWith(email: email.trim());
        await _persistProfile();
      }
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    if (!_firebaseAvailable) {
      return;
    }

    _isAuthBusy = true;
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }
}
