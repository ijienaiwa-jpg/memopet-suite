import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';

import 'package:flutter/material.dart';

/// 原创现代极简设计系统：柔和渐变、毛玻璃、统一圆角与间距。
class AppTheme {
  static const double radiusS = 10;
  static const double radiusM = 16;
  static const double radiusL = 24;
  static const double space = 12;

  static const seed = Color(0xFF5B6CFF);
  static const accent = Color(0xFFFF8A65);

  static const noteColors = <String, Color>{
    'default': Color(0xFFE8ECFF),
    'coral': Color(0xFFFFD9D1),
    'mint': Color(0xFFCFF3E4),
    'sky': Color(0xFFD4EAFF),
    'lavender': Color(0xFFE6DDFF),
    'sand': Color(0xFFFFEDCB),
    'rose': Color(0xFFFFDCE8),
  };

  static const stickyColors = <String, Color>{
    'yellow': Color(0xFFFFE9A8),
    'pink': Color(0xFFFFD3DE),
    'blue': Color(0xFFCDE7FF),
    'green': Color(0xFFD0F2DC),
    'purple': Color(0xFFE4D9FF),
    'gray': Color(0xFFE5E9F0),
  };

  static ThemeData light({String fontFamily = 'system', double fontSize = 15}) =>
      _build(Brightness.light, fontFamily, fontSize);

  static ThemeData dark({String fontFamily = 'system', double fontSize = 15}) =>
      _build(Brightness.dark, fontFamily, fontSize);

  static ThemeData _build(Brightness brightness, String fontFamily, double fontSize) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      secondary: accent,
    );
    final textTheme = Typography.blackMountainView.apply(
      fontFamily: fontFamily == 'system' ? null : fontFamily,
      bodyColor: isDark ? const Color(0xFFECEFF7) : const Color(0xFF1E2233),
      displayColor: isDark ? const Color(0xFFF4F6FC) : const Color(0xFF14172A),
    ).copyWith(
      bodyMedium: TextStyle(fontSize: fontSize, height: 1.5),
      titleLarge: TextStyle(fontSize: fontSize + 9, fontWeight: FontWeight.w700),
      titleMedium: TextStyle(fontSize: fontSize + 3, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(fontSize: fontSize + 1, fontWeight: FontWeight.w600),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      textTheme: textTheme,
      scaffoldBackgroundColor: isDark ? const Color(0xFF111320) : const Color(0xFFF6F7FB),
      cardTheme: CardThemeData(
        elevation: isDark ? 4 : 8,
        shadowColor: isDark ? Colors.black54 : const Color(0x1A3B4B8B),
        color: isDark ? const Color(0xFF1B1E2D) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusM)),
        margin: const EdgeInsets.all(8),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusS)),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF232737) : const Color(0xFFF0F2F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusS),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: isDark ? const Color(0xFF171A27) : Colors.white,
        selectedIconTheme: IconThemeData(color: scheme.primary),
        selectedLabelTextStyle: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: isDark ? const Color(0xFF171A27) : Colors.white,
        selectedItemColor: scheme.primary,
        unselectedItemColor: isDark ? Colors.white54 : Colors.black45,
        type: BottomNavigationBarType.fixed,
        elevation: 12,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide.none,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radiusL)),
        backgroundColor: isDark ? const Color(0xFF1B1E2D) : Colors.white,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        },
      ),
      visualDensity: VisualDensity.adaptivePlatformDensity,
    );
  }

  /// 柔和渐变背景容器
  static BoxDecoration gradient(bool isDark, {double radius = radiusL, Color? color}) =>
      BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        gradient: color == null
            ? LinearGradient(
          colors: isDark
              ? [const Color(0xFF20243A), const Color(0xFF171A29)]
              : [Colors.white, const Color(0xFFF3F5FD)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        )
            : null,
        boxShadow: [
          BoxShadow(
            color: isDark ? Colors.black45 : const Color(0x122B378F),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      );

  /// 毛玻璃效果
  static Widget glass({
    required Widget child,
    required BuildContext context,
    double blur = 18,
    double opacity = 0.12,
    BorderRadius? borderRadius,
    EdgeInsets? padding,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(radiusM),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: (isDark ? Colors.white : Colors.white).withOpacity(opacity),
            borderRadius: borderRadius ?? BorderRadius.circular(radiusM),
            border: Border.all(
              color: (isDark ? Colors.white : Colors.black).withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : Colors.black).withOpacity(0.12),
                blurRadius: blur,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
