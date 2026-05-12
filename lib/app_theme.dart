import 'package:flutter/material.dart';

class AppCategory {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const AppCategory({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });
}

class AppTheme {
  AppTheme._();

  static const Color primary = Color(0xFFE65100);
  static const Color primaryDark = Color(0xFFAC1900);
  static const Color accent = Color(0xFFFFB300);
  static const Color background = Color(0xFFFFF8F1);
  static const Color surface = Colors.white;
  static const Color textPrimary = Color(0xFF2C1810);
  static const Color textSecondary = Color(0xFF6D4C41);
  static const Color star = Color(0xFFFFB300);
  static const Color error = Color(0xFFD32F2F);

  static const List<AppCategory> categories = <AppCategory>[
    AppCategory(key: 'com',     label: 'Rice',        icon: Icons.rice_bowl,        color: Color(0xFFE65100)),
    AppCategory(key: 'pho',     label: 'Noodles',     icon: Icons.ramen_dining,     color: Color(0xFFD84315)),
    AppCategory(key: 'cafe',    label: 'Coffee',      icon: Icons.local_cafe,       color: Color(0xFF6D4C41)),
    AppCategory(key: 'lau',     label: 'Hotpot / BBQ', icon: Icons.outdoor_grill,   color: Color(0xFFC62828)),
    AppCategory(key: 'fast',    label: 'Fast food',   icon: Icons.fastfood,         color: Color(0xFFFB8C00)),
    AppCategory(key: 'dessert', label: 'Dessert',     icon: Icons.icecream,         color: Color(0xFFEC407A)),
    AppCategory(key: 'street',  label: 'Street food', icon: Icons.storefront,       color: Color(0xFF8D6E63)),
    AppCategory(key: 'other',   label: 'Other',       icon: Icons.restaurant_menu,  color: Color(0xFF757575)),
  ];

  static AppCategory categoryByKey(String key) {
    for (final AppCategory c in categories) {
      if (c.key == key) return c;
    }
    return categories.last;
  }

  static ThemeData light() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      primary: primary,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 2,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: error, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.grey.shade100,
        selectedColor: primary.withValues(alpha: 0.15),
        labelStyle: const TextStyle(color: textPrimary),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: primary,
        unselectedItemColor: Color(0xFF9E9E9E),
        type: BottomNavigationBarType.fixed,
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEEEEEE),
        thickness: 1,
        space: 1,
      ),
      textTheme: const TextTheme(
        titleLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(color: textPrimary),
        bodySmall: TextStyle(color: textSecondary),
      ),
    );
  }

  static ThemeData dark() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: Brightness.dark,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}
