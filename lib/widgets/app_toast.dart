import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppToastType { success, error, warning, info }

class AppToast {
  AppToast._();

  static OverlayEntry? _currentEntry;
  static Timer? _timer;

  static void show(
    BuildContext context,
    String message, {
    AppToastType type = AppToastType.info,
    Duration duration = const Duration(seconds: 3),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) {
      return;
    }

    _timer?.cancel();
    _currentEntry?.remove();

    final entry = OverlayEntry(
      builder: (context) => _ToastOverlay(
        message: message,
        type: type,
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    _timer = Timer(duration, () {
      _currentEntry?.remove();
      _currentEntry = null;
      _timer = null;
    });
  }
}

class _ToastOverlay extends StatelessWidget {
  final String message;
  final AppToastType type;

  const _ToastOverlay({
    required this.message,
    required this.type,
  });

  Color _accent(BuildContext context) {
    switch (type) {
      case AppToastType.success:
        return context.appIncome;
      case AppToastType.error:
        return context.appExpense;
      case AppToastType.warning:
        return context.appWarning;
      case AppToastType.info:
        return context.appPrimary;
    }
  }

  IconData get _icon {
    switch (type) {
      case AppToastType.success:
        return Icons.check_circle_outline;
      case AppToastType.error:
        return Icons.error_outline;
      case AppToastType.warning:
        return Icons.warning_amber_rounded;
      case AppToastType.info:
        return Icons.info_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final keyboardInset = mediaQuery.viewInsets.bottom;
    final bottomOffset =
        keyboardInset > 0 ? keyboardInset + 16 : mediaQuery.padding.bottom + 88;
    final accent = _accent(context);
    return IgnorePointer(
      ignoring: true,
      child: SafeArea(
        top: false,
        bottom: false,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            margin: EdgeInsets.fromLTRB(16, 0, 16, bottomOffset),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color:
                  context.isDarkMode ? const Color(0xFF17192B) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: accent.withValues(alpha: 0.28)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.24),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            constraints: const BoxConstraints(maxWidth: 440),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon, color: accent, size: 20),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: context.appForeground,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      height: 1.35,
                      decoration: TextDecoration.none,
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
