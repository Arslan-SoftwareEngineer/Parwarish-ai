import 'package:flutter/material.dart';
import '../services/theme_service.dart';

class AppTheme {
  // ===========================================================
  // "Calm Lagoon" palette — one continuous teal theme.
  // Child side anchors on soft teal, parent side on deep teal.
  // Peach is the single warm accent, used ONLY for rewards,
  // streaks, badges, progress bars and pet mood.
  // ===========================================================

  // Child side
  static const Color childPrimary = Color(0xFF4FB6AC);
  static const Color childPrimaryLight = Color(0xFF7FCFC6);
  static const Color childPrimaryDark = Color(0xFF2F8F86);
  static const Color childTint = Color(0xFFDDF1EE);
  static const Color childBackground = Color(0xFFEEF8F6);

  // Parent side
  static const Color parentPrimary = Color(0xFF2F7A78);
  static const Color parentPrimaryDark = Color(0xFF225E5C);
  static const Color parentTint = Color(0xFFDCEAEA);
  static const Color parentBackground = Color(0xFFF2F6F6);

  // Warm reward accent (rewards, streaks, badges, progress, pet mood)
  static const Color rewardAccent = Color(0xFFFFB38A);
  static const Color rewardAccentDeep = Color(0xFFE8956A);
  static const Color rewardAccentLight = Color(0xFFFFE3D1);
  static const Color rewardAccentSoft = Color(0xFFFFF4EC);
  static const Color onRewardAccent = Color(0xFF3A2010);

  // Success (soft teal-green) and gentle alert (no strong red)
  static const Color success = Color(0xFF5BBF9A);
  static const Color successDark = Color(0xFF2E7D62);
  static const Color successLight = Color(0xFFE6F6EF);
  static const Color successBorder = Color(0xFFBFE6D5);
  static const Color gentleAlert = Color(0xFFD9776B);
  static const Color gentleAlertLight = Color(0xFFFBEDEA);

  // Neutral borders
  static const Color borderSoft = Color(0xFFD9E7E5);
  static const Color mutedSurface = Color(0xFFEAF2F1);

  // Light Palette
  static const Color scaffoldBackground = childBackground;
  static const Color cardSurface = Colors.white;
  static const Color textPrimary = Color(0xFF1D2A2E);
  static const Color textSecondary = Color(0xFF5B6B70);
  static const Color textLight = Color(0xFF8E9DA1);

  // Dark Palette (same hues adapted for dark surfaces)
  static const Color darkScaffoldBackground = Color(0xFF0F1D1F);
  static const Color darkCardSurface = Color(0xFF17292C);
  static const Color darkTextPrimary = Color(0xFFEEF8F6);
  static const Color darkTextSecondary = Color(0xFF9DB4B3);
  static const Color darkBorder = Color(0xFF27413F);
  static const Color darkChildPrimary = Color(0xFF5CC2B8);
  static const Color darkParentPrimary = Color(0xFF4A9C99);

  // Legacy accent names, now mapped into the Calm Lagoon family so
  // existing references keep compiling without any rainbow colours.
  static const Color primaryOrange = rewardAccent;
  static const Color primaryPink = rewardAccentDeep;
  static const Color electricBlue = childPrimary;
  static const Color electricCyan = childPrimaryLight;
  static const Color mintGreen = success;
  static const Color neonGreen = Color(0xFF8FD5BE);
  static const Color purpleStart = parentPrimary;
  static const Color purpleEnd = childPrimary;
  static const Color yellowAccent = Color(0xFFFFCBA8);
  static const Color amberGold = rewardAccentDeep;

  // Gradient Presets (all in the teal family; reward is peach)
  static const LinearGradient childGradient = LinearGradient(
    colors: [childPrimary, childPrimaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient parentGradient = LinearGradient(
    colors: [parentPrimary, childPrimary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient rewardGradient = LinearGradient(
    colors: [rewardAccent, Color(0xFFFFCBA8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangePinkGradient = LinearGradient(
    colors: [Color(0xFF45ABA1), childPrimaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient blueCyanGradient = childGradient;

  static const LinearGradient greenMintGradient = LinearGradient(
    colors: [Color(0xFF52B59A), Color(0xFF8FD5BE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleBlueGradient = parentGradient;

  static const LinearGradient sunshineGradient = rewardGradient;

  static const LinearGradient calmLavenderGradient = LinearGradient(
    colors: [Color(0xFF3E9C93), Color(0xFF79C7BF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Support-level gradients (therapist portal), softened into the same family
  static const LinearGradient severeGradient = LinearGradient(
    colors: [Color(0xFFE8956A), Color(0xFFFFC7A6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient moderateGradient = LinearGradient(
    colors: [Color(0xFF2F7A78), Color(0xFF6FB8C9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient mildGradient = LinearGradient(
    colors: [Color(0xFF4FB6AC), Color(0xFF8FD5BE)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Color Scheme Helpers
  static Color getPrimaryColor(AppColorScheme scheme) {
    switch (scheme) {
      case AppColorScheme.teal:
        return childPrimary;
      case AppColorScheme.blue:
        return const Color(0xFF5A9BD4);
      case AppColorScheme.green:
        return const Color(0xFF5BB58A);
      case AppColorScheme.purple:
        return const Color(0xFF9A8BD0);
      case AppColorScheme.pink:
        return const Color(0xFFE39AB0);
      case AppColorScheme.orange:
        return const Color(0xFFF2A273);
    }
  }

  static Color getSecondaryColor(AppColorScheme scheme) {
    switch (scheme) {
      case AppColorScheme.teal:
        return childPrimaryLight;
      case AppColorScheme.blue:
        return const Color(0xFF8CC3E8);
      case AppColorScheme.green:
        return const Color(0xFF93D3B2);
      case AppColorScheme.purple:
        return const Color(0xFFC1B7E6);
      case AppColorScheme.pink:
        return const Color(0xFFF2C2D0);
      case AppColorScheme.orange:
        return rewardAccent;
    }
  }

  static LinearGradient getSchemeGradient(AppColorScheme scheme) {
    return LinearGradient(
      colors: [getPrimaryColor(scheme), getSecondaryColor(scheme)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );
  }

  /// Parent-side overlay: swaps the soft child teal for the deep parent
  /// teal (only while the default Calm Lagoon scheme is active, so a
  /// user-picked scheme is respected).
  static ThemeData parentOverlay(ThemeData base) {
    final cs = base.colorScheme;
    final usingLagoon = cs.primary == childPrimary || cs.primary == darkChildPrimary;
    if (!usingLagoon) return base;
    final isDark = base.brightness == Brightness.dark;
    final primary = isDark ? darkParentPrimary : parentPrimary;
    return base.copyWith(
      scaffoldBackgroundColor: isDark ? base.scaffoldBackgroundColor : parentBackground,
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: isDark ? base.appBarTheme.backgroundColor : parentBackground,
      ),
      colorScheme: cs.copyWith(primary: primary, secondary: childPrimary),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: (base.elevatedButtonTheme.style ?? const ButtonStyle()).copyWith(
          backgroundColor: WidgetStatePropertyAll(primary),
        ),
      ),
    );
  }

  // Heavy Soft Drop Shadow Generators
  static List<BoxShadow> heavyShadow(
    Color color, {
    double opacity = 0.35,
    double blur = 20,
    double spread = 0,
    Offset offset = const Offset(0, 8),
  }) {
    return [
      BoxShadow(
        color: color.withValues(alpha: opacity),
        blurRadius: blur,
        spreadRadius: spread,
        offset: offset,
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.04),
        blurRadius: 6,
        spreadRadius: 0,
        offset: const Offset(0, 2),
      ),
    ];
  }

  static List<BoxShadow> softCardShadow = [
    BoxShadow(
      color: const Color(0xFF1D2A2E).withValues(alpha: 0.07),
      blurRadius: 16,
      spreadRadius: 0,
      offset: const Offset(0, 6),
    ),
    BoxShadow(
      color: const Color(0xFF1D2A2E).withValues(alpha: 0.03),
      blurRadius: 4,
      spreadRadius: 0,
      offset: const Offset(0, 1),
    ),
  ];

  static ThemeData get themeData => lightTheme();

  // Light Theme
  static ThemeData lightTheme({AppColorScheme scheme = AppColorScheme.teal}) {
    final primary = getPrimaryColor(scheme);
    final secondary = getSecondaryColor(scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: scaffoldBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: scaffoldBackground,
        brightness: Brightness.light,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: scaffoldBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: borderSoft, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: borderSoft, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: primary, width: 2.2),
        ),
        labelStyle: const TextStyle(color: textSecondary, fontWeight: FontWeight.w500),
      ),
    );
  }

  // Dark Theme
  static ThemeData darkTheme({AppColorScheme scheme = AppColorScheme.teal}) {
    final primary = scheme == AppColorScheme.teal ? darkChildPrimary : getPrimaryColor(scheme);
    final secondary = getSecondaryColor(scheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkScaffoldBackground,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        primary: primary,
        secondary: secondary,
        surface: darkScaffoldBackground,
        brightness: Brightness.dark,
      ),
      fontFamily: 'Roboto',
      appBarTheme: const AppBarTheme(
        backgroundColor: darkScaffoldBackground,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: darkTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.2,
        ),
        iconTheme: IconThemeData(color: darkTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: darkCardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: darkBorder, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCardSurface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: darkBorder, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: darkBorder, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: primary, width: 2.2),
        ),
        labelStyle: const TextStyle(color: darkTextSecondary, fontWeight: FontWeight.w500),
      ),
    );
  }
}
