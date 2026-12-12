import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../../theme/app_theme.dart';
import '../../widgets/celebration_overlay.dart';
import '../../services/goal_session_context.dart';

/// Shared Firestore logger for curriculum games.
Future<void> logCurriculumGameActivity({
  required String childId,
  required String moduleName,
  required String interactionType,
  required String skillCategory,
  required DateTime startTime,
}) async {
  final duration = math.max(1, DateTime.now().difference(startTime).inSeconds);
  try {
    if (Firebase.apps.isNotEmpty) {
      await FirebaseFirestore.instance
          .collection('children')
          .doc(childId)
          .collection('activity_logs')
          .add({
        ...GoalSessionContext.logFields(),
        'module_name': moduleName,
        'interaction_type': interactionType,
        'skill_category': skillCategory,
        'completed_at': FieldValue.serverTimestamp(),
        'duration_seconds': duration,
      });
    }
  } catch (e) {
    debugPrint('$moduleName activity log error: $e');
  }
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
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 18,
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
