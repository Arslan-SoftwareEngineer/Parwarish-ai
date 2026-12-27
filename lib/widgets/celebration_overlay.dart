import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lottie/lottie.dart';
import '../services/tts_service.dart';
import '../theme/app_theme.dart';
import '../ui/kit.dart';

/// What the open activity reports back: finished or not, and how many extra
/// tries it took. Set by games and lessons, read by the Child Space.
class ActivityResult {
  static bool completed = false;
  static int struggles = 0;

  static void reset() {
    completed = false;
    struggles = 0;
  }

  /// A try that did not work out. The child sees a hint, never an error.
  static void miss() {
    if (!completed) struggles++;
  }
}

/// Shown once at the end of every activity: one star, said out loud.
class CelebrationOverlay extends StatefulWidget {
  const CelebrationOverlay({super.key, required this.onContinue, required this.moduleTitle});
  final VoidCallback onContinue;
  final String moduleTitle;
  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay> {
  @override
  void initState() {
    super.initState();
    ActivityResult.completed = true;
    TtsService.instance.speak(tr('Well done! You earned a star.', 'شاباش! آپ کو ستارہ ملا۔'), langCode: tr('en', 'ur'));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final still = MediaQuery.disableAnimationsOf(context);
    return Material(
      color: Colors.black.withValues(alpha: .55),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Panel(
                radius: 32,
                padding: const EdgeInsets.fromLTRB(26, 26, 26, 22),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: Stack(alignment: Alignment.center, children: [
                      const Icon(Icons.star_rounded, color: Brand.amber, size: 118).animate().scaleXY(begin: still ? 1 : .4, end: 1, duration: still ? 0.ms : 450.ms, curve: Curves.easeOutBack),
                      if (!still) Lottie.asset('assets/animations/celebration.json', repeat: false, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  Text(tr('Well done!', 'شاباش!'), style: t.headlineMedium, textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(widget.moduleTitle, style: t.bodyLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(color: Brand.amber.withValues(alpha: .18), borderRadius: BorderRadius.circular(18)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.star_rounded, color: Brand.amber, size: 32),
                      const SizedBox(width: 8),
                      Flexible(child: Text(tr('One more star', 'ایک اور ستارہ'), style: t.titleMedium)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 60), textStyle: t.titleMedium), onPressed: widget.onContinue, child: Text(tr('Continue', 'جاری رکھیں'))),
                ]),
              ),
            ),
          ),
        ),
      ).animate().fadeIn(duration: still ? 0.ms : 250.ms),
    );
  }
}
