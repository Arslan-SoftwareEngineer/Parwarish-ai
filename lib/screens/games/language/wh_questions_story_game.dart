import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _StoryStep {
  final String id;
  final String labelEn;
  final String labelUr;
  final IconData icon;
  final Color color;

  const _StoryStep({
    required this.id,
    required this.labelEn,
    required this.labelUr,
    required this.icon,
    required this.color,
  });
}

class _WhQuestion {
  final String whTagEn;
  final String whTagUr;
  final String storyEn;
  final String storyUr;
  final String questionEn;
  final String questionUr;
  final String correctAnswer;
  final List<_StoryStep> choices;
  final String hintEn;
  final String hintUr;

  const _WhQuestion({
    required this.whTagEn,
    required this.whTagUr,
    required this.storyEn,
    required this.storyUr,
    required this.questionEn,
    required this.questionUr,
    required this.correctAnswer,
    required this.choices,
    required this.hintEn,
    required this.hintUr,
  });
}

/// Interactive Story Sequencing & Wh-Questions Quest (Intermediate & Advanced).
class WhQuestionsStoryGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const WhQuestionsStoryGame({super.key, this.childId, this.isUrdu});

  @override
  State<WhQuestionsStoryGame> createState() => _WhQuestionsStoryGameState();
}

class _WhQuestionsStoryGameState extends State<WhQuestionsStoryGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  // Phase 0: 3-card sequence ordering (First -> Next -> Last)
  // Phase 1..4: Wh-Questions about short stories & pictures
  int _stageIndex = 0; // 0 = sequence puzzle, 1..4 = wh-questions
  final List<String> _pickedOrder = [];
  String? _gentleHint;
  bool _isCompleted = false;

  static const List<_StoryStep> _sequenceCards = [
    _StoryStep(
      id: 'first',
      labelEn: '1. Plant the Seed',
      labelUr: '۱۔ بیج بوئیں',
      icon: Icons.grain_rounded,
      color: Color(0xFFD97706),
    ),
    _StoryStep(
      id: 'next',
      labelEn: '2. Water the Pot',
      labelUr: '۲۔ پانی دیں',
      icon: Icons.water_drop_rounded,
      color: Color(0xFF0284C7),
    ),
    _StoryStep(
      id: 'last',
      labelEn: '3. Flower Blooms!',
      labelUr: '۳۔ پھول کھل گیا!',
      icon: Icons.local_florist_rounded,
      color: Color(0xFF10B981),
    ),
  ];

  // Presented out of order so the child puts them in sequence!
  static const List<_StoryStep> _shuffledSequenceCards = [
    _StoryStep(
      id: 'last',
      labelEn: 'Flower Blooms!',
      labelUr: 'پھول کھل گیا!',
      icon: Icons.local_florist_rounded,
      color: Color(0xFF10B981),
    ),
    _StoryStep(
      id: 'first',
      labelEn: 'Plant the Seed',
      labelUr: 'بیج بوئیں',
      icon: Icons.grain_rounded,
      color: Color(0xFFD97706),
    ),
    _StoryStep(
      id: 'next',
      labelEn: 'Water the Pot',
      labelUr: 'پانی دیں',
      icon: Icons.water_drop_rounded,
      color: Color(0xFF0284C7),
    ),
  ];

  static const List<_WhQuestion> _whQuestions = [
    _WhQuestion(
      whTagEn: 'WHO? Question',
      whTagUr: 'کون؟ سوال',
      storyEn: 'Sara went to the park with her puppy and threw a red ball.',
      storyUr: 'سارہ اپنے کتے کے ساتھ پارک گئی اور اس نے لال گیند پھینکی۔',
      questionEn: 'WHO went to the park?',
      questionUr: 'پارک کون گیا؟',
      correctAnswer: 'sara',
      choices: [
        _StoryStep(id: 'sara', labelEn: 'Sara', labelUr: 'سارہ', icon: Icons.face_3_rounded, color: Color(0xFFEC4899)),
        _StoryStep(id: 'doctor', labelEn: 'The Baker', labelUr: 'نانبائی', icon: Icons.bakery_dining_rounded, color: Color(0xFFF59E0B)),
        _StoryStep(id: 'bus', labelEn: 'A Bus', labelUr: 'بس', icon: Icons.directions_bus_rounded, color: Color(0xFF3B82F6)),
      ],
      hintEn: 'Listen to the start of the story: Sara went to the park!',
      hintUr: 'کہانی کے شروع پر غور کریں: سارہ پارک گئی!',
    ),
    _WhQuestion(
      whTagEn: 'WHERE? Question',
      whTagUr: 'کہاں؟ سوال',
      storyEn: 'Little fish swim happily inside the deep blue ocean.',
      storyUr: 'چھوٹی مچھلیاں گہرے نیلے سمندر میں خوشی سے تیرتی ہیں۔',
      questionEn: 'WHERE do the fish swim?',
      questionUr: 'مچھلیاں کہاں تیرتی ہیں؟',
      correctAnswer: 'ocean',
      choices: [
        _StoryStep(id: 'bed', labelEn: 'On a Bed', labelUr: 'بستر پر', icon: Icons.bed_rounded, color: Color(0xFF8B5CF6)),
        _StoryStep(id: 'ocean', labelEn: 'In the Ocean', labelUr: 'سمندر میں', icon: Icons.waves_rounded, color: Color(0xFF0284C7)),
        _StoryStep(id: 'tree', labelEn: 'In a Tree', labelUr: 'درخت پر', icon: Icons.park_rounded, color: Color(0xFF10B981)),
      ],
      hintEn: 'Fish live in water — the blue ocean!',
      hintUr: 'مچھلیاں پانی یعنی سمندر میں رہتی ہیں!',
    ),
    _WhQuestion(
      whTagEn: 'WHEN? Question',
      whTagUr: 'کب؟ سوال',
      storyEn: 'At night, the stars sparkle and we sleep in our cozy bed.',
      storyUr: 'رات کو ستارے چمکتے ہیں اور ہم اپنے بستر پر سوتے ہیں۔',
      questionEn: 'WHEN do stars sparkle in the sky?',
      questionUr: 'آسمان پر ستارے کب چمکتے ہیں؟',
      correctAnswer: 'night',
      choices: [
        _StoryStep(id: 'night', labelEn: 'At Night', labelUr: 'رات کو', icon: Icons.nights_stay_rounded, color: Color(0xFF4F46E5)),
        _StoryStep(id: 'morning', labelEn: 'At Breakfast', labelUr: 'ناشتے پر', icon: Icons.wb_sunny_rounded, color: Color(0xFFF59E0B)),
        _StoryStep(id: 'lunch', labelEn: 'At Noon', labelUr: 'دوپہر کو', icon: Icons.lunch_dining_rounded, color: Color(0xFF10B981)),
      ],
      hintEn: 'Stars come out when it is dark at night!',
      hintUr: 'ستارے رات کے اندھیرے میں نکلتے ہیں!',
    ),
    _WhQuestion(
      whTagEn: 'WHICH? Question',
      whTagUr: 'کون سا؟ سوال',
      storyEn: 'Omar has a speedy race car and a slow garden snail.',
      storyUr: 'عمر کے پاس ایک تیز ریس کار اور ایک سست گھونگھا ہے۔',
      questionEn: 'WHICH one is faster?',
      questionUr: 'ان میں سے کون سا زیادہ تیز ہے؟',
      correctAnswer: 'car',
      choices: [
        _StoryStep(id: 'snail', labelEn: 'Snail', labelUr: 'گھونگھا', icon: Icons.bug_report_rounded, color: Color(0xFF10B981)),
        _StoryStep(id: 'car', labelEn: 'Race Car', labelUr: 'ریس کار', icon: Icons.directions_car_rounded, color: Color(0xFFEF4444)),
        _StoryStep(id: 'pillow', labelEn: 'Pillow', labelUr: 'تکیہ', icon: Icons.bed_rounded, color: Color(0xFF8B5CF6)),
      ],
      hintEn: 'A race car zooms fast!',
      hintUr: 'ریس کار بہت تیز چلتی ہے!',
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
            ? 'کہانی کو ترتیب سے لگائیں: پہلے کیا ہوتا ہے، پھر کیا، اور آخر میں کیا؟'
            : 'Put the story in order! Tap what happens first, next, and last!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    } else {
      final q = _whQuestions[_stageIndex - 1];
      await TtsService.instance.speak(
        _isUrdu ? '${q.storyUr} ${q.questionUr}' : '${q.storyEn} ${q.questionEn}',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  void _onTapSequenceCard(_StoryStep card) {
    if (_isCompleted || _stageIndex != 0) return;
    final expectedId = _sequenceCards[_pickedOrder.length].id;

    if (card.id == expectedId) {
      HapticFeedback.lightImpact();
      setState(() {
        _pickedOrder.add(card.id);
        _gentleHint = null;
      });
      TtsService.instance.speak(
        _isUrdu ? card.labelUr : card.labelEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );

      if (_pickedOrder.length == _sequenceCards.length) {
        Future.delayed(const Duration(milliseconds: 700), () {
          if (!mounted) return;
          setState(() => _stageIndex = 1);
          _speakStagePrompt();
        });
      }
    } else {
      HapticFeedback.selectionClick();
      final hint = _pickedOrder.isEmpty
          ? (_isUrdu ? 'سب سے پہلے بیج بونا ہوتا ہے!' : 'First, we plant the little seed in the pot!')
          : _pickedOrder.length == 1
              ? (_isUrdu ? 'پھر پودے کو پانی دیتے ہیں!' : 'Next, we give the seed fresh water!')
              : (_isUrdu ? 'آخر میں پھول کھلتا ہے!' : 'Last, the flower blooms!');
      setState(() => _gentleHint = hint);
      TtsService.instance.speak(hint, langCode: _isUrdu ? 'ur' : 'en');
    }
  }

  void _onTapWhChoice(_StoryStep choice) {
    if (_isCompleted || _stageIndex == 0) return;
    final q = _whQuestions[_stageIndex - 1];

    if (choice.id == q.correctAnswer) {
      HapticFeedback.mediumImpact();
      TtsService.instance.speak(
        _isUrdu ? 'شاباش! بالکل درست!' : 'Great listening! That is right!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      setState(() {
        _gentleHint = null;
        if (_stageIndex < _whQuestions.length) {
          _stageIndex++;
          Future.delayed(const Duration(milliseconds: 500), _speakStagePrompt);
        } else {
          _completeGame();
        }
      });
    } else {
      HapticFeedback.selectionClick();
      setState(() => _gentleHint = _isUrdu ? q.hintUr : q.hintEn);
      TtsService.instance.speak(
        _isUrdu ? q.hintUr : q.hintEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Story & Wh-Quest',
      interactionType: 'touch_game',
      skillCategory: 'receptive_language',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalStages = 1 + _whQuestions.length;

    return CurriculumGameScaffold(
      title: _isUrdu ? 'کہانی اور سوالات' : 'Story & Wh-Quest',
      categoryLabel: _isUrdu ? 'کہانی کی ترتیب اور کون/کہاں/کب' : 'Story Order & Wh-Questions • Language',
      currentRound: _stageIndex + 1,
      totalRounds: totalStages,
      accentColor: const Color(0xFF0284C7),
      backgroundColors: const [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'کہانی اور سوالات مکمل!' : 'Story & Wh-Quest Complete!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakStagePrompt,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _stageIndex == 0 ? _buildSequenceStage() : _buildWhStage(_whQuestions[_stageIndex - 1]),
      ),
    );
  }

  Widget _buildSequenceStage() {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              Text(
                _isUrdu ? 'کہانی کی ترتیب لگائیں (۱، ۲، ۳)' : 'Order the Story Cards: First → Next → Last',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 14),
              Row(
                children: List.generate(3, (idx) {
                  final isFilled = idx < _pickedOrder.length;
                  final step = isFilled ? _sequenceCards[idx] : null;
                  return Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
                      decoration: BoxDecoration(
                        color: isFilled ? step!.color.withValues(alpha: 0.14) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isFilled ? step!.color : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            isFilled ? step!.icon : Icons.looks_one_rounded,
                            color: isFilled ? step!.color : const Color(0xFF94A3B8),
                            size: 28,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            isFilled
                                ? (_isUrdu ? step!.labelUr : step!.labelEn)
                                : (idx == 0 ? (_isUrdu ? 'پہلے' : 'First') : idx == 1 ? (_isUrdu ? 'پھر' : 'Next') : (_isUrdu ? 'آخر' : 'Last')),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: isFilled ? step!.color : const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ..._shuffledSequenceCards.map((card) {
          final isPicked = _pickedOrder.contains(card.id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              key: Key('story_seq_${card.id}'),
              onTap: isPicked ? null : () => _onTapSequenceCard(card),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isPicked ? Colors.grey.shade100 : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isPicked ? Colors.grey.shade300 : card.color.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                  boxShadow: isPicked ? null : AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: card.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(card.icon, color: card.color, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _isUrdu ? card.labelUr : card.labelEn,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: isPicked ? Colors.grey : AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    if (isPicked) const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildWhStage(_WhQuestion q) {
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
                  _isUrdu ? q.whTagUr : q.whTagEn,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF0369A1)),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isUrdu ? q.storyUr : q.storyEn,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textSecondary, height: 1.4),
              ),
              const SizedBox(height: 14),
              Text(
                _isUrdu ? q.questionUr : q.questionEn,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        ...q.choices.map((c) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              key: Key('wh_choice_${c.id}'),
              onTap: () => _onTapWhChoice(c),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.color.withValues(alpha: 0.3), width: 1.5),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: c.color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(c.icon, color: c.color, size: 30),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _isUrdu ? c.labelUr : c.labelEn,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }
}
