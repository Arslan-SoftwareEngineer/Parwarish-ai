import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _InstructionTarget {
  final String id;
  final String labelEn;
  final String labelUr;
  final IconData icon;
  final Color color;

  const _InstructionTarget({
    required this.id,
    required this.labelEn,
    required this.labelUr,
    required this.icon,
    required this.color,
  });
}

class _StepSequenceRound {
  final String tagEn;
  final String tagUr;
  final String instructionEn;
  final String instructionUr;
  final List<String> requiredSequence;

  const _StepSequenceRound({
    required this.tagEn,
    required this.tagUr,
    required this.instructionEn,
    required this.instructionUr,
    required this.requiredSequence,
  });
}

/// Attending Skills + Multi-Step Receptive Instructions Game:
/// Round 1: Eye-contact / Name-call focus ("Look at Buddy's eyes & tap What?").
/// Rounds 2-4: Gives Two Objects, 2-Step Instructions, & 3-Step Instructions.
class AttendingNameEyeGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const AttendingNameEyeGame({super.key, this.childId, this.isUrdu});

  @override
  State<AttendingNameEyeGame> createState() => _AttendingNameEyeGameState();
}

class _AttendingNameEyeGameState extends State<AttendingNameEyeGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  // Stage 0 = Name Call & Eye Contact Focus (5 gentle taps/seconds)
  // Stage 1..3 = Multi-Step Instructions & Give Two Objects
  int _stageIndex = 0;
  int _eyeFocusTaps = 0;
  bool _askedWhat = false;
  final List<String> _tappedSteps = [];
  String? _gentleHint;
  bool _isCompleted = false;

  static const List<_InstructionTarget> _targets = [
    _InstructionTarget(id: 'star', labelEn: 'Blue Star', labelUr: 'نیلا ستارہ', icon: Icons.star_rounded, color: Color(0xFF2563EB)),
    _InstructionTarget(id: 'apple', labelEn: 'Red Apple', labelUr: 'لال سیب', icon: Icons.apple_rounded, color: Color(0xFFEF4444)),
    _InstructionTarget(id: 'bell', labelEn: 'Golden Bell', labelUr: 'سنہری گھنٹی', icon: Icons.notifications_active_rounded, color: Color(0xFFF59E0B)),
    _InstructionTarget(id: 'ball', labelEn: 'Green Ball', labelUr: 'سبز گیند', icon: Icons.sports_soccer_rounded, color: Color(0xFF10B981)),
  ];

  static const List<_StepSequenceRound> _multiStepRounds = [
    _StepSequenceRound(
      tagEn: 'Give Two Objects (Maurice p. 111)',
      tagUr: 'دو چیزیں دیں',
      instructionEn: 'Give me the Green Ball AND the Red Apple!',
      instructionUr: 'مجھے سبز گیند اور لال سیب دونوں دیں!',
      requiredSequence: ['ball', 'apple'],
    ),
    _StepSequenceRound(
      tagEn: '2-Step Instruction',
      tagUr: 'دو مراحل والی ہدایت',
      instructionEn: 'First tap the Blue Star, THEN ring the Golden Bell!',
      instructionUr: 'پہلے نیلے ستارے کو چھوئیں، پھر سنہری گھنٹی بجائیں!',
      requiredSequence: ['star', 'bell'],
    ),
    _StepSequenceRound(
      tagEn: '3-Step Instruction (Advanced)',
      tagUr: 'تین مراحل والی ہدایت',
      instructionEn: 'Tap the Red Apple, then the Blue Star, then the Green Ball!',
      instructionUr: 'پہلے لال سیب، پھر نیلا ستارہ، اور آخر میں سبز گیند دبائیں!',
      requiredSequence: ['apple', 'star', 'ball'],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakStagePrompt();
  }

  Future<void> _speakStagePrompt() async {
    if (_stageIndex == 0) {
      await TtsService.instance.speak(
        _isUrdu
            ? 'دوست نے آپ کا نام پکارا! اس کی آنکھوں پر ۵ بار توجہ سے ٹیپ کریں اور "جی؟" دبائیں!'
            : 'Buddy is calling your name! Look at Buddy\'s eyes 5 times, then tap "What?"!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    } else {
      final r = _multiStepRounds[_stageIndex - 1];
      await TtsService.instance.speak(
        _isUrdu ? r.instructionUr : r.instructionEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  void _onTapEyes() {
    if (_isCompleted || _stageIndex != 0 || _eyeFocusTaps >= 5) return;
    HapticFeedback.lightImpact();
    setState(() {
      _eyeFocusTaps++;
      _gentleHint = null;
    });
    if (_eyeFocusTaps >= 5) {
      TtsService.instance.speak(
        _isUrdu ? 'شاباش! اب "جی؟" کا بٹن دبائیں!' : 'Great looking! Now tap "What?" to answer!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  void _onTapWhatButton() {
    if (_isCompleted || _stageIndex != 0) return;
    if (_eyeFocusTaps < 5) {
      setState(() {
        _gentleHint = _isUrdu
            ? 'پہلے دوست کی آنکھوں پر ۵ بار دیکھ کر ٹیپ کریں!'
            : 'First look at Buddy\'s eyes and tap 5 times!';
      });
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _askedWhat = true;
      _gentleHint = null;
    });
    TtsService.instance.speak(
      _isUrdu ? 'جی؟ بہت خوب!' : 'What? Awesome answering!',
      langCode: _isUrdu ? 'ur' : 'en',
    );
    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _stageIndex = 1);
      _speakStagePrompt();
    });
  }

  void _onTapInstructionTarget(_InstructionTarget target) {
    if (_isCompleted || _stageIndex == 0) return;
    final round = _multiStepRounds[_stageIndex - 1];
    final nextIdx = _tappedSteps.length;
    if (nextIdx >= round.requiredSequence.length) return;

    // For stage 1 ("Give Two Objects"), accept either order as long as both are picked!
    final bool isValid = _stageIndex == 1
        ? round.requiredSequence.contains(target.id) && !_tappedSteps.contains(target.id)
        : round.requiredSequence[nextIdx] == target.id;

    if (isValid) {
      HapticFeedback.lightImpact();
      setState(() {
        _tappedSteps.add(target.id);
        _gentleHint = null;
      });
      TtsService.instance.speak(
        _isUrdu ? target.labelUr : target.labelEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );

      if (_tappedSteps.length == round.requiredSequence.length) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          if (_stageIndex < _multiStepRounds.length) {
            setState(() {
              _stageIndex++;
              _tappedSteps.clear();
              _gentleHint = null;
            });
            _speakStagePrompt();
          } else {
            _completeGame();
          }
        });
      }
    } else {
      HapticFeedback.selectionClick();
      final expectedId = round.requiredSequence[nextIdx];
      final expectedTarget = _targets.firstWhere((t) => t.id == expectedId);
      final hint = _stageIndex == 1
          ? (_isUrdu ? 'سبز گیند اور لال سیب چنیں!' : 'Pick the Green Ball and the Red Apple!')
          : (_isUrdu
              ? 'اگلا قدم: ${expectedTarget.labelUr} دبائیں!'
              : 'Next step: tap the ${expectedTarget.labelEn}!');
      setState(() => _gentleHint = hint);
      TtsService.instance.speak(hint, langCode: _isUrdu ? 'ur' : 'en');
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Look & Listen Hero',
      interactionType: 'touch_game',
      skillCategory: 'imitation_attending',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalStages = 1 + _multiStepRounds.length;

    return CurriculumGameScaffold(
      title: _isUrdu ? 'توجہ اور سننے کا ہیرو' : 'Look & Listen Hero',
      categoryLabel: _isUrdu ? 'توجہ اور ہدایات • رویہ کی مہارت' : 'Attending & Multi-Step • Behavioral Skills',
      currentRound: _stageIndex + 1,
      totalRounds: totalStages,
      accentColor: const Color(0xFF0284C7),
      backgroundColors: const [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'شاندار توجہ اور سننے کا ہیرو!' : 'Look & Listen Hero!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakStagePrompt,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _stageIndex == 0 ? _buildAttendingStage() : _buildMultiStepStage(_multiStepRounds[_stageIndex - 1]),
      ),
    );
  }

  Widget _buildAttendingStage() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              Text(
                _isUrdu ? 'نام پکارنے پر آنکھوں میں دیکھیں' : 'Respond to Name & Hold Eye Focus',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                _isUrdu ? 'توجہ: $_eyeFocusTaps / 5 سیکنڈ' : 'Focus Seconds: $_eyeFocusTaps / 5',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0284C7)),
              ),
              const SizedBox(height: 18),
              GestureDetector(
                key: const Key('attending_eye_target'),
                onTap: _onTapEyes,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [Color(0xFF38BDF8), Color(0xFF0284C7)],
                    ),
                    boxShadow: AppTheme.heavyShadow(const Color(0xFF0284C7), opacity: 0.35),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          CircleAvatar(radius: 16, backgroundColor: Colors.white, child: CircleAvatar(radius: 8, backgroundColor: Color(0xFF0F172A))),
                          SizedBox(width: 22),
                          CircleAvatar(radius: 16, backgroundColor: Colors.white, child: CircleAvatar(radius: 8, backgroundColor: Color(0xFF0F172A))),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Icon(Icons.sentiment_very_satisfied_rounded, color: Colors.white, size: 36),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton.icon(
                  key: const Key('attending_what_btn'),
                  onPressed: _onTapWhatButton,
                  icon: Icon(_askedWhat ? Icons.check_circle_rounded : Icons.record_voice_over_rounded),
                  label: Text(
                    _isUrdu ? 'جی؟ میں سن رہا ہوں!' : 'Say "What?" (I\'m Listening!)',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _eyeFocusTaps >= 5 ? const Color(0xFF10B981) : const Color(0xFF94A3B8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMultiStepStage(_StepSequenceRound round) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F2FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _isUrdu ? round.tagUr : round.tagEn,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0369A1)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isUrdu ? round.instructionUr : round.instructionEn,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              Text(
                '${_tappedSteps.length} / ${round.requiredSequence.length}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0284C7)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          children: _targets.map((t) {
            final isDone = _tappedSteps.contains(t.id);
            return InkWell(
              key: Key('attending_target_${t.id}'),
              onTap: () => _onTapInstructionTarget(t),
              borderRadius: BorderRadius.circular(22),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDone ? t.color.withValues(alpha: 0.14) : Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: isDone ? t.color : t.color.withValues(alpha: 0.3),
                    width: isDone ? 2.5 : 1.5,
                  ),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(t.icon, color: t.color, size: 48),
                    const SizedBox(height: 10),
                    Text(
                      _isUrdu ? t.labelUr : t.labelEn,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
