import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import '../services/theme_service.dart';

/// Design tokens. Colours come from the logo: teal and violet hands around an
/// amber heart, with a green leaf. Everything visual is built from these.
class Brand {
  Brand._();

  static const teal = Color(0xFF0F7C7C);
  static const tealDeep = Color(0xFF0A5659);
  static const violet = Color(0xFF6558C4);
  static const amber = Color(0xFFF0A03C);
  static const amberDeep = Color(0xFFB86A12);
  static const leaf = Color(0xFF2F855A);
  static const coral = Color(0xFFBF4A3F);

  static const ink = Color(0xFF14262E);
  static const inkSoft = Color(0xFF50646D);
  static const page = Color(0xFFF2F7F8);
  static const line = Color(0xFFDCE6E9);
  static const pageDark = Color(0xFF0D1619);
  static const cardDark = Color(0xFF162327);
  static const lineDark = Color(0xFF2A3B41);

  static const radiusM = 16.0, radiusL = 24.0;

  static LinearGradient hero(ColorScheme cs) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: cs.brightness == Brightness.dark
            ? [Color.lerp(cs.primary, Colors.black, .62)!, Color.lerp(violet, Colors.black, .55)!]
            : [Color.lerp(cs.primary, Colors.black, .12)!, Color.lerp(cs.primary, violet, .72)!],
      );

  /// Two layers: a tight edge and a wide soft drop, tinted instead of grey.
  static List<BoxShadow> shadow(BuildContext context, {bool raised = false}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = dark ? Colors.black : const Color(0xFF12454B);
    return [
      BoxShadow(color: c.withValues(alpha: dark ? .35 : .06), blurRadius: 3, offset: const Offset(0, 1)),
      BoxShadow(color: c.withValues(alpha: dark ? (raised ? .5 : .32) : (raised ? .17 : .08)), blurRadius: raised ? 30 : 18, offset: Offset(0, raised ? 14 : 7)),
    ];
  }
}

class AppTheme {
  AppTheme._();

  // Names used by the games, mapped onto the brand so they share one palette.
  static const Color childPrimary = Brand.teal;
  static const Color childPrimaryDark = Brand.tealDeep;
  static const Color childTint = Color(0xFFDDF0F0);
  static const Color childBackground = Color(0xFFEFF7F7);
  static const Color scaffoldBackground = childBackground;
  static const Color textPrimary = Brand.ink;
  static const Color textSecondary = Brand.inkSoft;
  static const Color borderSoft = Brand.line;
  static const Color rewardAccent = Brand.amber;
  static const Color rewardAccentDeep = Brand.amberDeep;
  static const Color rewardAccentSoft = Color(0xFFFEF3E2);
  static const Color onRewardAccent = Color(0xFF4A2A06);
  static const Color success = Brand.leaf;
  static const Color mintGreen = Brand.leaf;
  static const Color electricBlue = Brand.teal;
  static const Color primaryOrange = Brand.amber;
  static const Color amberGold = Brand.amberDeep;

  static const orangePinkGradient = LinearGradient(colors: [Brand.teal, Color(0xFF3FA9A6)], begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const blueCyanGradient = LinearGradient(colors: [Brand.teal, Brand.violet], begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const greenMintGradient = LinearGradient(colors: [Brand.leaf, Color(0xFF6BB891)], begin: Alignment.topLeft, end: Alignment.bottomRight);
  static const sunshineGradient = LinearGradient(colors: [Brand.amber, Color(0xFFF7C476)], begin: Alignment.topLeft, end: Alignment.bottomRight);

  static List<BoxShadow> heavyShadow(Color color, {double opacity = .3, double blur = 20, Offset offset = const Offset(0, 8)}) =>
      [BoxShadow(color: color.withValues(alpha: opacity), blurRadius: blur, offset: offset)];
  static final List<BoxShadow> softCardShadow = [
    BoxShadow(color: const Color(0xFF12454B).withValues(alpha: .09), blurRadius: 18, offset: const Offset(0, 7)),
    BoxShadow(color: const Color(0xFF12454B).withValues(alpha: .05), blurRadius: 3, offset: const Offset(0, 1)),
  ];

  /// Every choice keeps white button text readable (contrast above 4.5:1).
  static Color getPrimaryColor(AppColorScheme scheme) => switch (scheme) {
        AppColorScheme.teal => Brand.teal,
        AppColorScheme.blue => const Color(0xFF2A68AE),
        AppColorScheme.green => const Color(0xFF2C7A52),
        AppColorScheme.purple => const Color(0xFF6A50B5),
        AppColorScheme.pink => const Color(0xFFAE4169),
        AppColorScheme.orange => const Color(0xFFAB5518),
      };

  static ThemeData lightTheme({AppColorScheme scheme = AppColorScheme.teal}) => _build(getPrimaryColor(scheme), Brightness.light);
  static ThemeData darkTheme({AppColorScheme scheme = AppColorScheme.teal}) => _build(getPrimaryColor(scheme), Brightness.dark);

  static ThemeData _build(Color seed, Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final primary = dark ? Color.lerp(seed, Colors.white, .42)! : seed;
    final ink = dark ? const Color(0xFFE9F1F2) : Brand.ink;
    final soft = dark ? const Color(0xFFA6B9BF) : Brand.inkSoft;
    final page = dark ? Brand.pageDark : Brand.page;
    final card = dark ? Brand.cardDark : Colors.white;
    final line = dark ? Brand.lineDark : Brand.line;
    final fieldLine = dark ? line : const Color(0xFFC9D6DA);
    final cs = ColorScheme.fromSeed(seedColor: seed, brightness: brightness).copyWith(
      primary: primary,
      onPrimary: dark ? const Color(0xFF06282A) : Colors.white,
      primaryContainer: Color.lerp(card, seed, dark ? .38 : .13),
      onPrimaryContainer: dark ? Colors.white : Color.lerp(seed, Colors.black, .35),
      secondary: dark ? const Color(0xFFB3AAF2) : Brand.violet,
      secondaryContainer: Color.lerp(card, seed, dark ? .34 : .13),
      onSecondaryContainer: dark ? Colors.white : Color.lerp(seed, Colors.black, .35),
      tertiary: Brand.amber,
      error: dark ? const Color(0xFFF2A79F) : Brand.coral,
      onError: dark ? const Color(0xFF3B0D08) : Colors.white,
      errorContainer: Color.lerp(card, Brand.coral, dark ? .35 : .12),
      onErrorContainer: dark ? const Color(0xFFFFE1DD) : const Color(0xFF7C261D),
      surface: card,
      onSurface: ink,
      onSurfaceVariant: soft,
      surfaceContainerLowest: card,
      surfaceContainerLow: card,
      surfaceContainer: Color.lerp(card, seed, dark ? .08 : .035),
      surfaceContainerHigh: Color.lerp(card, seed, dark ? .12 : .06),
      surfaceContainerHighest: Color.lerp(card, seed, dark ? .16 : .09),
      outline: dark ? const Color(0xFF60767D) : const Color(0xFF8DA1A9),
      outlineVariant: line,
      surfaceTint: Colors.transparent,
    );

    final base = ThemeData(useMaterial3: true, brightness: brightness, colorScheme: cs, scaffoldBackgroundColor: page, fontFamily: 'DMSans');
    // Sizes are only filled in later by Flutter, so take them now; without them
    // app bar and dialog titles fall back to small print.
    final b = base.typography.englishLike.merge(base.textTheme);
    TextStyle? t(TextStyle? s, FontWeight w, [double spacing = 0, double? height]) => s?.copyWith(fontWeight: w, letterSpacing: spacing, height: height, color: ink);
    final text = b.copyWith(
      displaySmall: t(b.displaySmall, FontWeight.w800, -1),
      headlineMedium: t(b.headlineMedium, FontWeight.w800, -.6, 1.2),
      headlineSmall: t(b.headlineSmall, FontWeight.w700, -.4, 1.25),
      titleLarge: t(b.titleLarge, FontWeight.w700, -.3),
      titleMedium: t(b.titleMedium, FontWeight.w700, -.1),
      titleSmall: t(b.titleSmall, FontWeight.w600),
      bodyLarge: t(b.bodyLarge, FontWeight.w400, 0, 1.5),
      bodyMedium: t(b.bodyMedium, FontWeight.w400, 0, 1.45),
      bodySmall: b.bodySmall?.copyWith(color: soft, letterSpacing: 0, height: 1.4),
      labelLarge: t(b.labelLarge, FontWeight.w600),
    );

    OutlineInputBorder border(Color c, [double w = 1.2]) => OutlineInputBorder(borderRadius: BorderRadius.circular(Brand.radiusM), borderSide: BorderSide(color: c, width: w));
    RoundedRectangleBorder round(double r) => RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
    final filled = _button(cs, rest: 3, solid: true);

    return base.copyWith(
      textTheme: text,
      dividerTheme: DividerThemeData(color: line, space: 32, thickness: 1),
      appBarTheme: AppBarTheme(backgroundColor: page, foregroundColor: ink, elevation: 0, scrolledUnderElevation: 0, centerTitle: false, titleTextStyle: text.titleLarge),
      cardTheme: CardThemeData(color: card, elevation: 0, margin: const EdgeInsets.symmetric(vertical: 6), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: line))),
      filledButtonTheme: FilledButtonThemeData(style: filled),
      elevatedButtonTheme: ElevatedButtonThemeData(style: filled.copyWith(backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? cs.surfaceContainerHighest : primary), foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? soft : cs.onPrimary))),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _button(cs, rest: 1.5).copyWith(
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.hovered) ? cs.surfaceContainerHighest : card),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? soft : (dark ? primary : Color.lerp(seed, Colors.black, .12))),
          side: WidgetStateProperty.resolveWith((s) => BorderSide(color: s.contains(WidgetState.disabled) ? line : (s.contains(WidgetState.hovered) || s.contains(WidgetState.focused) ? primary : Color.lerp(line, cs.outline, .45)!), width: s.contains(WidgetState.focused) ? 2 : 1.2)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: _button(cs, rest: 0).copyWith(
          minimumSize: const WidgetStatePropertyAll(Size(56, 44)),
          padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.hovered) ? cs.primaryContainer : cs.surfaceContainerHigh),
          side: WidgetStateProperty.resolveWith((s) => BorderSide(color: s.contains(WidgetState.focused) ? primary : line, width: s.contains(WidgetState.focused) ? 2 : 1)),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(style: ButtonStyle(minimumSize: const WidgetStatePropertyAll(Size(48, 48)), shape: WidgetStatePropertyAll(round(14)), mouseCursor: WidgetStateMouseCursor.clickable)),
      floatingActionButtonTheme: FloatingActionButtonThemeData(backgroundColor: primary, foregroundColor: cs.onPrimary, elevation: 6, hoverElevation: 12, extendedTextStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700), shape: round(18)),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
        border: border(line),
        enabledBorder: border(fieldLine),
        focusedBorder: border(primary, 2),
        errorBorder: border(cs.error),
        focusedErrorBorder: border(cs.error, 2),
        labelStyle: TextStyle(color: soft, fontWeight: FontWeight.w500),
        hintStyle: TextStyle(color: soft.withValues(alpha: .8)),
        errorMaxLines: 3,
        helperMaxLines: 3,
      ),
      chipTheme: ChipThemeData(backgroundColor: card, selectedColor: cs.primaryContainer, side: BorderSide(color: fieldLine), labelStyle: text.labelLarge, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), shape: round(12), showCheckmark: true),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(Size(48, 46)),
          backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : card),
          foregroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? cs.onPrimary : ink),
          side: WidgetStatePropertyAll(BorderSide(color: fieldLine)),
          shape: WidgetStatePropertyAll(round(14)),
          textStyle: WidgetStatePropertyAll(text.labelLarge),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: card,
        elevation: 0,
        height: 70,
        indicatorColor: cs.primaryContainer,
        labelTextStyle: WidgetStateProperty.resolveWith((s) => text.labelMedium?.copyWith(fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500, letterSpacing: 0, color: s.contains(WidgetState.selected) ? primary : soft)),
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(color: s.contains(WidgetState.selected) ? primary : soft)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: cs.onPrimary,
        unselectedLabelColor: soft,
        labelStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        unselectedLabelStyle: text.labelLarge,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(color: primary, borderRadius: BorderRadius.circular(12)),
        splashBorderRadius: BorderRadius.circular(12),
      ),
      dialogTheme: DialogThemeData(backgroundColor: card, elevation: 24, shape: round(26), titleTextStyle: text.titleLarge, contentTextStyle: text.bodyMedium),
      bottomSheetTheme: BottomSheetThemeData(backgroundColor: card, modalBackgroundColor: card, elevation: 24, dragHandleColor: fieldLine, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
      listTileTheme: ListTileThemeData(iconColor: soft, titleTextStyle: text.titleSmall?.copyWith(fontSize: 15.5), subtitleTextStyle: text.bodySmall?.copyWith(fontSize: 13.5), shape: round(14)),
      tooltipTheme: TooltipThemeData(decoration: BoxDecoration(color: Brand.ink, borderRadius: BorderRadius.circular(10)), textStyle: const TextStyle(color: Colors.white, fontSize: 13)),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: primary, linearTrackColor: cs.surfaceContainerHighest, circularTrackColor: Colors.transparent),
      pageTransitionsTheme: PageTransitionsTheme(builders: {
        for (final p in TargetPlatform.values) p: p == TargetPlatform.iOS ? const CupertinoPageTransitionsBuilder() : const _FadeSlide(),
      }),
    );
  }

  /// Shape, size, a soft light from above on [solid] buttons, and a shadow
  /// that lifts on hover and settles when pressed.
  static ButtonStyle _button(ColorScheme cs, {required double rest, bool solid = false}) => ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(64, 50)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 22, vertical: 13)),
        shape: const WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(15)))),
        textStyle: const WidgetStatePropertyAll(TextStyle(fontFamily: 'DMSans', fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0)),
        elevation: WidgetStateProperty.resolveWith((s) {
          if (s.contains(WidgetState.disabled)) return 0;
          if (s.contains(WidgetState.pressed)) return rest / 3;
          return s.contains(WidgetState.hovered) ? rest * 3 : rest;
        }),
        shadowColor: WidgetStatePropertyAll(cs.brightness == Brightness.dark ? Colors.black : Color.lerp(cs.primary, Colors.black, .35)!.withValues(alpha: .75)),
        side: solid ? WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.focused) ? BorderSide(color: cs.onSurface, width: 2) : BorderSide.none) : null,
        mouseCursor: WidgetStateMouseCursor.clickable,
        animationDuration: const Duration(milliseconds: 160),
        backgroundBuilder: !solid
            ? null
            : (context, states, child) => DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    gradient: states.contains(WidgetState.disabled)
                        ? null
                        : LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: states.contains(WidgetState.pressed) ? 0 : .16), Colors.white.withValues(alpha: 0)]),
                  ),
                  child: child,
                ),
      );
}

class _FadeSlide extends PageTransitionsBuilder {
  const _FadeSlide();
  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(opacity: curved, child: SlideTransition(position: Tween(begin: const Offset(0.05, 0), end: Offset.zero).animate(curved), child: child));
  }
}
