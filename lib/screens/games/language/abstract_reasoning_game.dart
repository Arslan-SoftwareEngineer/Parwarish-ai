import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _AbstractOption {
  final String id;
  final String textEn;
  final String textUr;
  final IconData icon;
  final Color color;

  const _AbstractOption({
    required this.id,
    required this.textEn,
    required this.textUr,
    required this.icon,
    required this.color,
  });
}

class _AbstractPuzzle {
  final String tagEn;
  final String tagUr;
  final String scenarioEn;
  final String scenarioUr;
  final String questionEn;
  final String questionUr;
  final IconData sceneIcon;
  final Color sceneColor;
  final String correctId;
  final String hintEn;
  final String hintUr;
  final List<_AbstractOption> options;

  const _AbstractPuzzle({
    required this.tagEn,
    required this.tagUr,
    required this.scenarioEn,
    required this.scenarioUr,
    required this.questionEn,
    required this.questionUr,
    required this.sceneIcon,
    required this.sceneColor,
    required this.correctId,
    required this.hintEn,
    required this.hintUr,
    required this.options,
  });
}

/// Advanced Abstract Language Game: Why?, If?, Logical Sentence Completions,
/// Picture Irregularities ("What's silly?"), Perspective Taking, & Factual Yes/No.
class AbstractReasoningGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const AbstractReasoningGame({super.key, this.childId, this.isUrdu});

  @override
  State<AbstractReasoningGame> createState() => _AbstractReasoningGameState();
}

class _AbstractReasoningGameState extends State<AbstractReasoningGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  int _roundIndex = 0;
  String? _gentleHint;
  bool _isCompleted = false;

  static const List<_AbstractPuzzle> _puzzles = [
    // 1. Why...?
    _AbstractPuzzle(
      tagEn: 'WHY? Reasoning',
      tagUr: 'کیوں؟ منطق',
      scenarioEn: 'It is raining outside and Ali opens his umbrella.',
      scenarioUr: 'باہر بارش ہو رہی ہے اور علی نے اپنی چھتری کھولی ہے۔',
      questionEn: 'WHY do we use an umbrella?',
      questionUr: 'ہم چھتری کیوں استعمال کرتے ہیں؟',
      sceneIcon: Icons.beach_access_rounded,
      sceneColor: Color(0xFF0284C7),
      correctId: 'stay_dry',
      hintEn: 'An umbrella keeps rain off our head so we stay dry!',
      hintUr: 'چھتری ہمیں بارش میں خشک رکھتی ہے!',
      options: [
        _AbstractOption(id: 'stay_dry', textEn: 'To stay dry in the rain', textUr: 'بارش میں خشک رہنے کے لیے', icon: Icons.umbrella_rounded, color: Color(0xFF0284C7)),
        _AbstractOption(id: 'bake_cake', textEn: 'To bake a birthday cake', textUr: 'کیک بنانے کے لیے', icon: Icons.cake_rounded, color: Color(0xFFF59E0B)),
        _AbstractOption(id: 'sleep', textEn: 'To brush our shoes', textUr: 'جوتے صاف کرنے کے لیے', icon: Icons.cleaning_services_rounded, color: Color(0xFF10B981)),
      ],
    ),
    // 2. If...? & Predicting Outcomes
    _AbstractPuzzle(
      tagEn: 'IF...? Prediction',
      tagUr: 'اگر...؟ اندازہ لگائیں',
      scenarioEn: 'Your hands got muddy while planting flowers.',
      scenarioUr: 'پودے لگاتے ہوئے آپ کے ہاتھ مٹی سے گندے ہو گئے۔',
      questionEn: 'IF your hands are muddy, what should you do next?',
      questionUr: 'اگر ہاتھ مٹی والے ہو جائیں تو کیا کرنا چاہیے؟',
      sceneIcon: Icons.clean_hands_rounded,
      sceneColor: Color(0xFF10B981),
      correctId: 'wash',
      hintEn: 'Soap and water make muddy hands clean!',
      hintUr: 'صابن اور پانی سے ہاتھ دھونے سے ہاتھ صاف ہو جاتے ہیں!',
      options: [
        _AbstractOption(id: 'wash', textEn: 'Wash hands with soap & water', textUr: 'صابن اور پانی سے ہاتھ دھوئیں', icon: Icons.soap_rounded, color: Color(0xFF10B981)),
        _AbstractOption(id: 'paint_wall', textEn: 'Touch the clean sofa', textUr: 'صوفے پر ہاتھ لگائیں', icon: Icons.chair_rounded, color: Color(0xFF8B5CF6)),
        _AbstractOption(id: 'wear_coat', textEn: 'Put on a winter hat', textUr: 'سردی کی ٹوپی پہنیں', icon: Icons.checkroom_rounded, color: Color(0xFFF59E0B)),
      ],
    ),
    // 3. Picture Irregularity ("What is silly/wrong?")
    _AbstractPuzzle(
      tagEn: 'Spot What Is Silly!',
      tagUr: 'عجیب بات پہچانیں!',
      scenarioEn: 'Look closely: A little fish is wearing boots and riding a bicycle on a cloud!',
      scenarioUr: 'غور سے دیکھیں: ایک مچھلی جوتے پہن کر بادل پر سائیکل چلا رہی ہے!',
      questionEn: 'What is irregular or silly in this scene?',
      questionUr: 'اس منظر میں کیا بات عجیب یا غلط ہے؟',
      sceneIcon: Icons.directions_bike_rounded,
      sceneColor: Color(0xFFEC4899),
      correctId: 'fish_bike',
      hintEn: 'Fish swim in water — they cannot ride bikes on clouds!',
      hintUr: 'مچھلی پانی میں تیرتی ہے، سائیکل نہیں چلا سکتی!',
      options: [
        _AbstractOption(id: 'fish_bike', textEn: 'Fish live in water, not riding bikes!', textUr: 'مچھلی پانی میں رہتی ہے، سائیکل نہیں چلاتی!', icon: Icons.waves_rounded, color: Color(0xFFEC4899)),
        _AbstractOption(id: 'sun_yellow', textEn: 'The sun is shining in the sky', textUr: 'سورج آسمان پر چمک رہا ہے', icon: Icons.wb_sunny_rounded, color: Color(0xFFF59E0B)),
        _AbstractOption(id: 'bird_fly', textEn: 'Birds have feathers', textUr: 'پرندوں کے پر ہوتے ہیں', icon: Icons.flutter_dash_rounded, color: Color(0xFF3B82F6)),
      ],
    ),
    // 4. Perspective Taking
    _AbstractPuzzle(
      tagEn: 'Another\'s Perspective',
      tagUr: 'دوسروں کے جذبات سمجھنا',
      scenarioEn: 'Zain dropped his favorite ice cream cone on the sidewalk.',
      scenarioUr: 'زین کی پسندیدہ آئس کریم زمین پر گر گئی۔',
      questionEn: 'How does Zain probably feel right now?',
      questionUr: 'اس وقت زین کیسا محسوس کر رہا ہوگا؟',
      sceneIcon: Icons.icecream_rounded,
      sceneColor: Color(0xFF8B5CF6),
      correctId: 'sad',
      hintEn: 'Losing a treat makes someone feel sad — we can give a kind hug!',
      hintUr: 'پسندیدہ چیز گرنے پر انسان اداس ہو جاتا ہے!',
      options: [
        _AbstractOption(id: 'sad', textEn: 'Sad and disappointed', textUr: 'اداس محسوس کر رہا ہے', icon: Icons.sentiment_dissatisfied_rounded, color: Color(0xFF6366F1)),
        _AbstractOption(id: 'sleepy', textEn: 'Ready for a race', textUr: 'دوڑ کے لیے تیار', icon: Icons.directions_run_rounded, color: Color(0xFF10B981)),
        _AbstractOption(id: 'laugh', textEn: 'Super excited', textUr: 'بہت خوش', icon: Icons.celebration_rounded, color: Color(0xFFF59E0B)),
      ],
    ),
    // 5. Logical Sentence Completion & Factual Yes/No
    _AbstractPuzzle(
      tagEn: 'Logical Completion',
      tagUr: 'جملہ مکمل کریں',
      scenarioEn: 'Think carefully about what keeps us warm!',
      scenarioUr: 'سوچ کر بتائیں سردی میں ہمیں کیا گرم رکھتا ہے!',
      questionEn: 'Finish the sentence: "We wear a warm jacket when the weather is..."',
      questionUr: 'جملہ مکمل کریں: "ہم گرم جیکٹ تب پہنتے ہیں جب موسم..."',
      sceneIcon: Icons.ac_unit_rounded,
      sceneColor: Color(0xFF2563EB),
      correctId: 'cold',
      hintEn: 'Snowflakes mean chilly cold weather!',
      hintUr: 'برف اور ٹھنڈ سردی کے موسم میں ہوتی ہے!',
      options: [
        _AbstractOption(id: 'cold', textEn: '...cold and snowy!', textUr: '...سرد اور ٹھنڈا ہو!', icon: Icons.ac_unit_rounded, color: Color(0xFF2563EB)),
        _AbstractOption(id: 'sunny_hot', textEn: '...super hot at the beach!', textUr: '...بہت گرم ہو!', icon: Icons.wb_sunny_rounded, color: Color(0xFFF59E0B)),
        _AbstractOption(id: 'purple', textEn: '...shaped like a square!', textUr: '...چوکور ہو!', icon: Icons.crop_square_rounded, color: Color(0xFF8B5CF6)),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakPuzzle();
  }

  Future<void> _speakPuzzle() async {
    if (_roundIndex >= _puzzles.length) return;
    final p = _puzzles[_roundIndex];
    await TtsService.instance.speak(
      _isUrdu ? '${p.scenarioUr} ${p.questionUr}' : '${p.scenarioEn} ${p.questionEn}',
      langCode: _isUrdu ? 'ur' : 'en',
    );
  }

  void _onSelect(_AbstractOption opt) {
    if (_isCompleted) return;
    final p = _puzzles[_roundIndex];

    if (opt.id == p.correctId) {
      HapticFeedback.mediumImpact();
      TtsService.instance.speak(
        _isUrdu ? 'زبردست سوچ! بالکل صحیح!' : 'Brilliant thinking! That makes total sense!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      setState(() {
        _gentleHint = null;
        if (_roundIndex < _puzzles.length - 1) {
          _roundIndex++;
          Future.delayed(const Duration(milliseconds: 500), _speakPuzzle);
        } else {
          _completeGame();
        }
      });
    } else {
      HapticFeedback.selectionClick();
      setState(() => _gentleHint = _isUrdu ? p.hintUr : p.hintEn);
      TtsService.instance.speak(
        _isUrdu ? p.hintUr : p.hintEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Why, If & Detective',
      interactionType: 'touch_game',
      skillCategory: 'abstract_language',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = _puzzles[_roundIndex];

    return CurriculumGameScaffold(
      title: _isUrdu ? 'کیوں اور اگر؟ جاسوس' : 'Why, If & Detective',
      categoryLabel: _isUrdu ? 'سوچیں اور حل کریں • منطقی زبان' : 'Think & Solve • Abstract Language',
      currentRound: _roundIndex + 1,
      totalRounds: _puzzles.length,
      accentColor: const Color(0xFFEC4899),
      backgroundColors: const [Color(0xFFFDF2F8), Color(0xFFFCE7F3)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'شاندار ذہین جاسوس!' : 'Abstract Thinking Detective!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakPuzzle,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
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
                      color: const Color(0xFFFCE7F3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isUrdu ? p.tagUr : p.tagEn,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFBE185D)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: 78,
                    height: 78,
                    decoration: BoxDecoration(
                      color: p.sceneColor.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(p.sceneIcon, color: p.sceneColor, size: 42),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isUrdu ? p.scenarioUr : p.scenarioEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _isUrdu ? p.questionUr : p.questionEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...p.options.map((opt) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  key: Key('abstract_opt_${opt.id}'),
                  onTap: () => _onSelect(opt),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: opt.color.withValues(alpha: 0.3), width: 1.5),
                      boxShadow: AppTheme.softCardShadow,
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: opt.color.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(opt.icon, color: opt.color, size: 28),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _isUrdu ? opt.textUr : opt.textEn,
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
        ),
      ),
    );
  }
}
