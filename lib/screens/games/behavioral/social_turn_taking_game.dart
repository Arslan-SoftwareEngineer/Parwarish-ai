import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _SocialPrompt {
  final String tagEn;
  final String tagUr;
  final String promptEn;
  final String promptUr;
  final String correctId;
  final String hintEn;
  final String hintUr;
  final List<Map<String, dynamic>> options;

  const _SocialPrompt({
    required this.tagEn,
    required this.tagUr,
    required this.promptEn,
    required this.promptUr,
    required this.correctId,
    required this.hintEn,
    required this.hintUr,
    required this.options,
  });
}

/// Social Skills & School Readiness Game:
/// Part 1: Turn-Taking Board Game with Buddy (Roll -> Wait for Buddy -> Roll to Finish!).
/// Part 2: Raising Hand, Offering Help, & Reciprocating Social Info.
class SocialTurnTakingGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const SocialTurnTakingGame({super.key, this.childId, this.isUrdu});

  @override
  State<SocialTurnTakingGame> createState() => _SocialTurnTakingGameState();
}

class _SocialTurnTakingGameState extends State<SocialTurnTakingGame> {
  late bool _isUrdu;

  int _childSpace = 0;
  int _buddySpace = 0;
  bool _isBuddyTurn = false;
  int _stageIndex = 0; // 0 = board turn-taking (reach space 4), 1..3 = school readiness social prompts
  String? _gentleHint;
  bool _isCompleted = false;
  final _mix = ChoiceMixer();
  Timer? _buddyTurnTimer;

  static const List<_SocialPrompt> _socialPrompts = [
    _SocialPrompt(
      tagEn: 'Raise your hand',
      tagUr: 'اسکول کی تیاری: ہاتھ کھڑا کرنا',
      promptEn: 'The teacher asks: "Who knows what color the sky is?" What should you do first?',
      promptUr: 'استاد نے سوال پوچھا ہے! جواب دینے سے پہلے کیا کرنا چاہیے؟',
      correctId: 'raise_hand',
      hintEn: 'Raise your hand quietly and wait to be called on!',
      hintUr: 'جواب دینے کے لیے خاموشی سے اپنا ہاتھ کھڑا کریں!',
      options: [
        {
          'id': 'raise_hand',
          'en': 'Raise hand quietly',
          'ur': 'خاموشی سے ہاتھ کھڑا کریں',
          'icon': Icons.pan_tool_rounded,
          'color': Color(0xFF8B5CF6),
        },
        {
          'id': 'shout',
          'en': 'Run around the room',
          'ur': 'کمرے میں بھاگیں',
          'icon': Icons.directions_run_rounded,
          'color': Color(0xFFF59E0B),
        },
      ],
    ),
    _SocialPrompt(
      tagEn: 'Offer help',
      tagUr: 'سماجی مہارت: مدد کی پیشکش',
      promptEn: 'Buddy dropped his crayons on the floor! What is a kind thing to say?',
      promptUr: 'آپ کے دوست کے رنگ زمین پر گر گئے! آپ کیا پیاری بات کہیں گے؟',
      correctId: 'help_peer',
      hintEn: 'We can offer to help our friend pick them up!',
      hintUr: 'ہم کہہ سکتے ہیں: "کیا میں آپ کی مدد کروں؟"',
      options: [
        {
          'id': 'help_peer',
          'en': '"Can I help you pick them up?"',
          'ur': '"کیا میں آپ کی مدد کروں؟"',
          'icon': Icons.volunteer_activism_rounded,
          'color': Color(0xFF10B981),
        },
        {
          'id': 'ignore',
          'en': 'Walk away silently',
          'ur': 'چپ چاپ چلے جائیں',
          'icon': Icons.exit_to_app_rounded,
          'color': Color(0xFF64748B),
        },
      ],
    ),
    _SocialPrompt(
      tagEn: 'Talk with a friend',
      tagUr: 'بات چیت میں حصہ لینا',
      promptEn: 'Buddy says: "I like playing with blocks!" How do you reply kindly?',
      promptUr: 'دوست کہتا ہے: "مجھے بلاکس سے کھیلنا پسند ہے!" آپ کیا جواب دیں گے؟',
      correctId: 'reciprocate',
      hintEn: 'Share what you like too or ask a friendly question!',
      hintUr: 'اپنی پسند بتائیں یا پیار سے بات آگے بڑھائیں!',
      options: [
        {
          'id': 'reciprocate',
          'en': '"I like toy cars! Let\'s play together!"',
          'ur': '"مجھے کھلونا گاڑیاں پسند ہیں! آئیں مل کر کھیلیں!"',
          'icon': Icons.forum_rounded,
          'color': Color(0xFF2563EB),
        },
        {
          'id': 'turn_back',
          'en': 'Say nothing at all',
          'ur': 'کچھ نہ بولیں',
          'icon': Icons.volume_off_rounded,
          'color': Color(0xFF64748B),
        },
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakStagePrompt();
  }

  @override
  void dispose() {
    _buddyTurnTimer?.cancel();
    super.dispose();
  }

  Future<void> _speakStagePrompt() async {
    if (!mounted) return;
    if (_stageIndex == 0) {
      await TtsService.instance.speak(
        _isUrdu
            ? 'دوست کے ساتھ باری باری بورڈ گیم کھیلیں! اپنا پانسہ دبائیں!'
            : 'Let\'s play a board game together! Tap Roll Turn for your turn!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    } else {
      final p = _socialPrompts[_stageIndex - 1];
      await TtsService.instance.speak(_isUrdu ? p.promptUr : p.promptEn, langCode: _isUrdu ? 'ur' : 'en');
    }
  }

  void _onRollTurn() {
    if (_isCompleted || _stageIndex != 0) return;

    if (_isBuddyTurn) {
      HapticFeedback.selectionClick();
      setState(() {
        _gentleHint = _isUrdu
            ? 'ابھی دوست کی باری ہے — صبر سے انتظار کریں!'
            : 'Nice waiting! It is Buddy\'s turn right now!';
      });
      return;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _childSpace = (_childSpace + 2).clamp(0, 4);
      _gentleHint = null;
    });

    TtsService.instance.speak(
      _isUrdu ? 'زبردست! اب دوست کی باری کا انتظار کریں۔' : 'Nice move! Now wait for Buddy\'s turn!',
      langCode: _isUrdu ? 'ur' : 'en',
    );

    if (_childSpace >= 4) {
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() => _stageIndex = 1);
        _speakStagePrompt();
      });
      return;
    }

    setState(() => _isBuddyTurn = true);
    _buddyTurnTimer?.cancel();
    _buddyTurnTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _buddySpace = (_buddySpace + 2).clamp(0, 4);
        _isBuddyTurn = false;
      });
      TtsService.instance.speak(
        _isUrdu ? 'زبردست انتظار! اب آپ کی باری ہے!' : 'Great waiting! Now it is your turn!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    });
  }

  void _onSelectSocialOption(String optionId) {
    if (_isCompleted || _stageIndex == 0) return;
    final p = _socialPrompts[_stageIndex - 1];

    if (optionId == p.correctId) {
      HapticFeedback.mediumImpact();
      TtsService.instance.speak(
        _isUrdu ? 'واہ! آپ بہت اچھے دوست ہیں!' : 'Wonderful! You are such a kind friend!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      setState(() {
        _gentleHint = null;
        if (_stageIndex < _socialPrompts.length) {
          _stageIndex++;
          Future.delayed(const Duration(milliseconds: 500), _speakStagePrompt);
        } else {
          _completeGame();
        }
      });
    } else {
      HapticFeedback.selectionClick();
      ActivityResult.miss();
      setState(() => _gentleHint = _isUrdu ? p.hintUr : p.hintEn);
      TtsService.instance.speak(_isUrdu ? p.hintUr : p.hintEn, langCode: _isUrdu ? 'ur' : 'en');
    }
  }

  Future<void> _completeGame() async {
    if (!mounted) return;
    setState(() => _isCompleted = true);
  }

  @override
  Widget build(BuildContext context) {
    final totalStages = 1 + _socialPrompts.length;

    return CurriculumGameScaffold(
      title: _isUrdu ? 'مل کر کھیلیں اور باری لیں' : 'Play Together Board',
      categoryLabel: _isUrdu ? 'مل کر کھیلیں' : 'Play & Share',
      currentRound: _stageIndex + 1,
      totalRounds: totalStages,
      accentColor: const Color(0xFF8B5CF6),
      backgroundColors: const [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'دوستی اور باری لینے کا چیمپئن!' : 'Friendly Team Player!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakStagePrompt,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _stageIndex == 0 ? _buildBoardStage() : _buildSocialPromptStage(_socialPrompts[_stageIndex - 1]),
      ),
    );
  }

  Widget _buildBoardStage() {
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
              Text(
                _isBuddyTurn
                    ? (_isUrdu ? 'دوست کی باری — انتظار کریں!' : 'Buddy\'s Turn — Wait Calmly!')
                    : (_isUrdu ? 'آپ کی باری ہے! آگے بڑھیں!' : 'Your Turn! Roll & Move!'),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: _isBuddyTurn ? const Color(0xFFD97706) : const Color(0xFF7C3AED),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              // 5-tile Board Track (0..4)
              Row(
                children: List.generate(5, (idx) {
                  final hasChild = _childSpace == idx;
                  final hasBuddy = _buddySpace == idx;
                  return Expanded(
                    child: Container(
                      height: 72,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: idx == 4 ? const Color(0xFFDCFCE7) : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: idx == 4 ? const Color(0xFF10B981) : const Color(0xFFCBD5E1),
                          width: 1.5,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (idx == 4)
                            const Icon(Icons.flag_rounded, color: Color(0xFF10B981), size: 18)
                          else
                            Text(
                              '${idx + 1}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          const SizedBox(height: 4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasChild) const Icon(Icons.face_rounded, color: Color(0xFF7C3AED), size: 20),
                                if (hasBuddy) const Icon(Icons.pets_rounded, color: Color(0xFFF59E0B), size: 20),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 58,
                child: ElevatedButton.icon(
                  key: const Key('social_roll_turn_btn'),
                  onPressed: _onRollTurn,
                  icon: Icon(_isBuddyTurn ? Icons.hourglass_top_rounded : Icons.casino_rounded),
                  label: Text(
                    _isBuddyTurn
                        ? (_isUrdu ? 'انتظار...' : 'Waiting for Buddy...')
                        : (_isUrdu ? 'میری باری چلائیں!' : 'Roll My Turn!'),
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isBuddyTurn ? AppTheme.rewardAccentDeep : AppTheme.childPrimary,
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

  Widget _buildSocialPromptStage(_SocialPrompt p) {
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
                decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(12)),
                child: Text(
                  _isUrdu ? p.tagUr : p.tagEn,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFF6D28D9)),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                _isUrdu ? p.promptUr : p.promptEn,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: AppTheme.textPrimary,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ..._mix(_stageIndex, p.options).map((opt) {
          final id = opt['id'] as String;
          final color = opt['color'] as Color;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              key: Key('social_opt_$id'),
              onTap: () => _onSelectSocialOption(id),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(opt['icon'] as IconData, color: color, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        _isUrdu ? opt['ur'] as String : opt['en'] as String,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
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
