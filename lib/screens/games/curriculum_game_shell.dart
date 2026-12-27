import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/celebration_overlay.dart';

export '../../widgets/celebration_overlay.dart' show ActivityResult;

/// The same choices in a new order each time a game is opened, so a child
/// learns the answer and not its place on the screen.
class ChoiceMixer {
  final int _seed = Random().nextInt(1 << 30);
  List<T> call<T>(int round, List<T> choices) => [...choices]..shuffle(Random(_seed + round));
}

/// The bar at the top of a game: leave, what it is called, hear it again.
class GameHeader extends StatelessWidget {
  const GameHeader({super.key, required this.title, required this.icon, required this.color, required this.onSpeak, this.dark = false});
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onSpeak;

  /// For games with a night-time background.
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final ink = dark ? Colors.white : AppTheme.textPrimary;
    final card = dark ? const Color(0xFF1E293B) : Colors.white;
    Widget button(Key key, IconData icon, String label, Color back, Color front, VoidCallback onTap) => Tooltip(
          message: label,
          child: DecoratedBox(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: AppTheme.softCardShadow),
            child: Material(
              color: back,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(key: key, onTap: onTap, borderRadius: BorderRadius.circular(16), child: SizedBox(width: 48, height: 48, child: Icon(icon, color: front, size: 24))),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(children: [
        button(const Key('game_back_btn'), Icons.arrow_back_rounded, 'Back', card, ink, () => Navigator.of(context).pop()),
        Expanded(
          child: Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 10),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(20), boxShadow: AppTheme.softCardShadow),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 8),
                Flexible(child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: ink))),
              ]),
            ),
          ),
        ),
        button(const Key('game_speak_btn'), Icons.volume_up_rounded, 'Hear it', color, Colors.white, onSpeak),
      ]),
    );
  }
}

/// Artwork is drawn for one width. On a narrower phone this shrinks it whole
/// instead of cutting off its edges.
class FitWidth extends StatelessWidget {
  const FitWidth(this.width, {super.key, required this.child});
  final double width;
  final Widget child;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) => box.maxWidth >= width ? child : FittedBox(fit: BoxFit.fitWidth, child: SizedBox(width: width, child: child)));
}

/// Sensory-friendly scaffold shared by curriculum mini-games.
class CurriculumGameScaffold extends StatelessWidget {
  final String title;
  final String categoryLabel;
  final int currentRound;
  final int totalRounds;
  final Color accentColor;
  final List<Color> backgroundColors;
  final bool isUrdu;
  final bool isCompleted;
  final String completionTitle;
  final String? gentleHint;
  final VoidCallback onSpeakPrompt;
  final VoidCallback onContinue;
  final Widget child;

  const CurriculumGameScaffold({
    super.key,
    required this.title,
    required this.categoryLabel,
    required this.currentRound,
    required this.totalRounds,
    required this.accentColor,
    required this.backgroundColors,
    required this.isUrdu,
    required this.isCompleted,
    required this.completionTitle,
    required this.onSpeakPrompt,
    required this.onContinue,
    required this.child,
    this.gentleHint,
  });

  @override
  Widget build(BuildContext context) {
    final progress = totalRounds > 0 ? (currentRound / totalRounds).clamp(0.0, 1.0) : 1.0;

    return Directionality(
      textDirection: isUrdu ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    // One continuous Calm Lagoon backdrop for every game.
                    colors: const [AppTheme.childBackground, Colors.white],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        InkWell(
                          key: const Key('game_back_btn'),
                          onTap: () => Navigator.of(context).pop(false),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: AppTheme.softCardShadow,
                            ),
                            child: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary, size: 22),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  height: 1.15,
                                  fontWeight: FontWeight.w900,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                categoryLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.childPrimaryDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.childPrimary.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '$currentRound/$totalRounds',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.childPrimaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          key: const Key('game_speak_btn'),
                          onTap: onSpeakPrompt,
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppTheme.childPrimary,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.volume_up_rounded, color: Colors.white, size: 20),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Smooth Progress Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.7),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.rewardAccent),
                      ),
                    ),
                  ),

                  if (gentleHint != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppTheme.rewardAccentSoft,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppTheme.rewardAccent),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.lightbulb_rounded, color: AppTheme.rewardAccentDeep, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                gentleHint!,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.onRewardAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 10),

                  Expanded(child: child),
                ],
              ),
            ),

            if (isCompleted)
              Positioned.fill(
                child: CelebrationOverlay(
                  moduleTitle: completionTitle,
                  onContinue: onContinue,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
