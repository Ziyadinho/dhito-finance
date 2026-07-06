import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFF0A0E1A);
  static const card = Color(0xFF141827);
  static const cardAlt = Color(0xFF1A2035);
  static const primary = Color(0xFF4A9EFF);
  static const green = Color(0xFF00D09C);
  static const red = Color(0xFFFF6B6B);
  static const yellow = Color(0xFFFCD34D);
  static const purple = Color(0xFFA78BFA);
  static const orange = Color(0xFFFB923C);
  static const pink = Color(0xFFF472B6);
  static const muted = Color(0xFF1E2640);
  static const mutedForeground = Color(0xFF8B93A8);
  static const foreground = Color(0xFFF0F4FF);
  static const border = Color(0xFF1E2640);
}

class LightAppColors {
  static const background = Color(0xFFF3F6FA);
  static const cardAlt = Color(0xFFE8EEF7);
  static const primary = Color(0xFF1D4ED8);
  static const green = Color(0xFF047857);
  static const red = Color(0xFFB91C1C);
  static const yellow = Color(0xFFB45309);
  static const purple = Color(0xFF6D28D9);
  static const orange = Color(0xFFC2410C);
  static const pink = Color(0xFFBE185D);
  static const muted = Color(0xFFDDE6F1);
  static const mutedForeground = Color(0xFF334155);
  static const foreground = Color(0xFF0B1220);
  static const border = Color(0xFFC6D3E1);
}

class AppTheme {
  static ThemeData get light {
    final base = ThemeData.light();
    return base.copyWith(
      scaffoldBackgroundColor: LightAppColors.background,
      colorScheme: const ColorScheme.light(
        primary: LightAppColors.primary,
        onPrimary: Colors.white,
        secondary: LightAppColors.green,
        onSecondary: Color(0xFF062C23),
        surface: Colors.white,
        onSurface: LightAppColors.foreground,
        error: LightAppColors.red,
        onError: Colors.white,
      ),
      dividerColor: LightAppColors.border,
      iconTheme: const IconThemeData(color: LightAppColors.foreground),
      textTheme: base.textTheme.apply(
        bodyColor: LightAppColors.foreground,
        displayColor: LightAppColors.foreground,
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: LightAppColors.primary,
        unselectedItemColor: LightAppColors.mutedForeground,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: LightAppColors.background,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: LightAppColors.foreground,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: LightAppColors.foreground),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LightAppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: LightAppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide:
              const BorderSide(color: LightAppColors.primary, width: 1.4),
        ),
        hintStyle: const TextStyle(color: LightAppColors.mutedForeground),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        modalBackgroundColor: Colors.white,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: LightAppColors.mutedForeground,
        textColor: LightAppColors.foreground,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: LightAppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: LightAppColors.primary,
          side: const BorderSide(color: LightAppColors.primary, width: 1.2),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: LightAppColors.primary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final base = ThemeData.dark();
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.primary,
        onPrimary: Colors.white,
        secondary: AppColors.green,
        onSecondary: Color(0xFF05291F),
        surface: AppColors.card,
        onSurface: AppColors.foreground,
        error: AppColors.red,
        onError: Colors.white,
      ),
      dividerColor: AppColors.border,
      iconTheme: const IconThemeData(color: AppColors.foreground),
      textTheme: base.textTheme.apply(
        bodyColor: AppColors.foreground,
        displayColor: AppColors.foreground,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.card,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.mutedForeground,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: AppColors.foreground,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: AppColors.foreground),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        hintStyle: const TextStyle(color: AppColors.mutedForeground),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.card,
        modalBackgroundColor: AppColors.card,
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.mutedForeground,
        textColor: AppColors.foreground,
      ),
    );
  }
}

extension AppThemeX on BuildContext {
  ThemeData get appTheme => Theme.of(this);
  ColorScheme get appColors => appTheme.colorScheme;
  bool get isDarkMode => appTheme.brightness == Brightness.dark;

  Color get appBackground =>
      isDarkMode ? AppColors.background : LightAppColors.background;
  Color get appCard => isDarkMode ? AppColors.card : Colors.white;
  Color get appCardAlt =>
      isDarkMode ? AppColors.cardAlt : LightAppColors.cardAlt;
  Color get appForeground =>
      isDarkMode ? AppColors.foreground : LightAppColors.foreground;
  Color get appMutedForeground =>
      isDarkMode ? AppColors.mutedForeground : LightAppColors.mutedForeground;
  Color get appBorder => isDarkMode ? AppColors.border : LightAppColors.border;
  Color get appMuted => isDarkMode ? AppColors.muted : LightAppColors.muted;
  Color get appPrimary =>
      isDarkMode ? AppColors.primary : LightAppColors.primary;
  Color get appIncome => isDarkMode ? AppColors.green : LightAppColors.green;
  Color get appExpense => isDarkMode ? AppColors.red : LightAppColors.red;
  Color get appWarning => isDarkMode ? AppColors.yellow : LightAppColors.yellow;
  Color get appPurple => isDarkMode ? AppColors.purple : LightAppColors.purple;
  Color get appOrange => isDarkMode ? AppColors.orange : LightAppColors.orange;
  Color get appPink => isDarkMode ? AppColors.pink : LightAppColors.pink;

  List<Color> get primaryPanelGradient => isDarkMode
      ? const [Color(0xFF1A2860), Color(0xFF0F1A40)]
      : const [Color(0xFF1D4ED8), Color(0xFF0284C7)];

  List<BoxShadow> get appCardShadow {
    if (isDarkMode) return const [];
    return [
      BoxShadow(
        color: const Color(0xFF0F172A).withValues(alpha: 0.08),
        blurRadius: 20,
        offset: const Offset(0, 10),
      ),
    ];
  }
}
