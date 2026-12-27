import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _AcademicChoice {
  final String id;
  final String display;

  const _AcademicChoice({required this.id, required this.display});
}

class _AcademicRound {
  final String tagEn;
  final String tagUr;
  final String questionEn;
  final String questionUr;
  final String visualBanner;
  final String correctId;
  final String hintEn;
  final String hintUr;
  final List<_AcademicChoice> choices;

  const _AcademicRound({
    required this.tagEn,
    required this.tagUr,
    required this.questionEn,
    required this.questionUr,
    required this.visualBanner,
    required this.correctId,
    required this.hintEn,
    required this.hintUr,
    required this.choices,
  });
}

/// Pre-Academic & Academic Curriculum Game covering:
/// Number-to-quantity, More vs Less, Uppercase-to-Lowercase letters,
/// Pattern completion, Rhyming words, and Single-digit addition.
class PreAcademicMatchGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const PreAcademicMatchGame({super.key, this.childId, this.isUrdu});

  @override
  State<PreAcademicMatchGame> createState() => _PreAcademicMatchGameState();
}

class _PreAcademicMatchGameState extends State<PreAcademicMatchGame> {
  late bool _isUrdu;

  int _roundIndex = 0;
  String? _gentleHint;
  bool _isCompleted = false;
  final _mix = ChoiceMixer();

  /// Rhymes only work in the language they are spoken in.
  static const _urduRhyme = _AcademicRound(
    tagEn: 'Rhyming Words',
    tagUr: 'ہم قافیہ الفاظ',
    questionEn: 'Which word rhymes with "بال"?',
    questionUr: '"بال" کا ہم آواز لفظ کون سا ہے؟',
    visualBanner: 'بال  ↔  ?',
    correctId: 'jaal',
    hintEn: 'بال and جال end with the same sound!',
    hintUr: 'بال اور جال کی آخری آواز ایک جیسی ہے!',
    choices: [
      _AcademicChoice(id: 'jaal', display: '🕸️ جال'),
      _AcademicChoice(id: 'phool', display: '🌸 پھول'),
      _AcademicChoice(id: 'kitab', display: '📖 کتاب'),
    ],
  );

  late final _rounds = [for (final r in _allRounds) _isUrdu && r.correctId == 'hat' ? _urduRhyme : r];

  static const List<_AcademicRound> _allRounds = [
    // 1. Matches number to quantity
    _AcademicRound(
      tagEn: 'How many?',
      tagUr: 'عدد اور تعداد',
      questionEn: 'Count the stars! Which number matches?',
      questionUr: 'ستارے گنیں! کون سا عدد درست ہے؟',
      visualBanner: '⭐  ⭐  ⭐  ⭐',
      correctId: '4',
      hintEn: 'Count slowly: 1, 2, 3, 4 stars!',
      hintUr: 'آہستہ گنیں: ۱، ۲، ۳، ۴ ستارے!',
      choices: [
        _AcademicChoice(id: '2', display: '2'),
        _AcademicChoice(id: '4', display: '4'),
        _AcademicChoice(id: '6', display: '6'),
      ],
    ),
    // 2. Identifies More vs Less
    _AcademicRound(
      tagEn: 'More & Less',
      tagUr: 'زیادہ اور کم',
      questionEn: 'Which plate has MORE apples?',
      questionUr: 'کس پلیٹ میں زیادہ سیب ہیں؟',
      visualBanner: 'Plate A: 🍎🍎   vs   Plate B: 🍎🍎🍎🍎🍎',
      correctId: 'plate_b',
      hintEn: '5 apples is more than 2 apples!',
      hintUr: '۵ سیب ۲ سیب سے زیادہ ہیں!',
      choices: [
        _AcademicChoice(id: 'plate_a', display: 'Plate A (2)'),
        _AcademicChoice(id: 'plate_b', display: 'Plate B (5)'),
      ],
    ),
    // 3. Uppercase to Lowercase Letters
    _AcademicRound(
      tagEn: 'Big and small letters',
      tagUr: 'بڑے اور چھوٹے حروف',
      questionEn: 'Match the big letter "M" to its small partner!',
      questionUr: 'بڑے حرف "M" کو اس کے چھوٹے حرف سے ملائیں!',
      visualBanner: 'M  ➔  ?',
      correctId: 'm',
      hintEn: 'Look for small "m" with two bumps!',
      hintUr: 'چھوٹا "m" چنیں!',
      choices: [
        _AcademicChoice(id: 'b', display: 'b'),
        _AcademicChoice(id: 'm', display: 'm'),
        _AcademicChoice(id: 's', display: 's'),
      ],
    ),
    // 4. Completes a Pattern
    _AcademicRound(
      tagEn: 'Complete the Pattern',
      tagUr: 'پیٹرن مکمل کریں',
      questionEn: 'What comes next in the pattern?',
      questionUr: 'اس ترتیب میں آگے کیا آئے گا؟',
      visualBanner: '🔴  🔵  🔴  🔵  🔴  ?',
      correctId: 'blue',
      hintEn: 'Red, Blue, Red, Blue, Red... next is Blue!',
      hintUr: 'لال، نیلا، لال، نیلا، لال... آگے نیلا آئے گا!',
      choices: [
        _AcademicChoice(id: 'blue', display: '🔵 Blue'),
        _AcademicChoice(id: 'red', display: '🔴 Red'),
        _AcademicChoice(id: 'green', display: '🟢 Green'),
      ],
    ),
    // 5. Rhyming Words (Advanced Academic #13)
    _AcademicRound(
      tagEn: 'Rhyming Words',
      tagUr: 'ہم قافیہ الفاظ',
      questionEn: 'Which word rhymes with "CAT"?',
      questionUr: '"CAT" کے ہم آواز کون سا لفظ ہے؟',
      visualBanner: '🐱 CAT  ↔  ?',
      correctId: 'hat',
      hintEn: 'CAT and HAT end with the same -AT sound!',
      hintUr: 'CAT اور HAT کی آخری آواز ایک جیسی ہے!',
      choices: [
        _AcademicChoice(id: 'hat', display: '🎩 HAT'),
        _AcademicChoice(id: 'sun', display: '☀️ SUN'),
        _AcademicChoice(id: 'cup', display: '☕ CUP'),
      ],
    ),
    // 6. Adds Single-Digit Numbers (Advanced Academic #15)
    _AcademicRound(
      tagEn: 'Add them up',
      tagUr: 'جمع کے سوالات',
      questionEn: 'Add the berries together: 2 + 3 = ?',
      questionUr: 'کل کتنے پھل ہیں: ۲ + ۳ = ؟',
      visualBanner: '🍓🍓  +  🍓🍓🍓  =  ?',
      correctId: '5',
      hintEn: 'Count all 5 berries together!',
      hintUr: 'سب کو ملا کر گنیں: ۱، ۲، ۳، ۴، ۵!',
      choices: [
        _AcademicChoice(id: '4', display: '4'),
        _AcademicChoice(id: '5', display: '5'),
        _AcademicChoice(id: '7', display: '7'),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakQuestion();
  }

  Future<void> _speakQuestion() async {
    if (!mounted) return;
    if (_roundIndex >= _rounds.length) return;
    final r = _rounds[_roundIndex];
    await TtsService.instance.speak(
      _isUrdu ? r.questionUr : r.questionEn,
      langCode: _isUrdu ? 'ur' : 'en',
    );
  }

  void _onSelect(_AcademicChoice choice) {
    if (_isCompleted) return;
    final r = _rounds[_roundIndex];

    if (choice.id == r.correctId) {
      HapticFeedback.mediumImpact();
      TtsService.instance.speak(
        _isUrdu ? 'شاباش! بالکل ٹھیک!' : 'Spot on! Great smart thinking!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      setState(() {
        _gentleHint = null;
        if (_roundIndex < _rounds.length - 1) {
          _roundIndex++;
          Future.delayed(const Duration(milliseconds: 500), _speakQuestion);
        } else {
          _completeGame();
        }
      });
    } else {
      HapticFeedback.selectionClick();
      ActivityResult.miss();
      setState(() => _gentleHint = _isUrdu ? r.hintUr : r.hintEn);
      TtsService.instance.speak(
        _isUrdu ? r.hintUr : r.hintEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  Future<void> _completeGame() async {
    if (!mounted) return;
    setState(() => _isCompleted = true);
  }

  @override
  Widget build(BuildContext context) {
    final r = _rounds[_roundIndex];

    return CurriculumGameScaffold(
      title: _isUrdu ? 'حروف، گنتی اور الفاظ' : 'Letters, Numbers & Words',
      categoryLabel: _isUrdu ? 'حروف اور گنتی' : 'Letters & Numbers',
      currentRound: _roundIndex + 1,
      totalRounds: _rounds.length,
      accentColor: const Color(0xFFF59E0B),
      backgroundColors: const [Color(0xFFFFFBEB), Color(0xFFFEF3C7)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'حروف اور گنتی مکمل!' : 'Pre-Academic Superstar!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakQuestion,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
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
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isUrdu ? r.tagUr : r.tagEn,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Color(0xFFB45309)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isUrdu ? r.questionUr : r.questionEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      r.visualBanner,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ..._mix(_roundIndex, r.choices).map((c) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 62,
                  child: ElevatedButton(
                    key: Key('academic_choice_${c.id}'),
                    onPressed: () => _onSelect(c),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.textPrimary,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: const BorderSide(color: Color(0xFFFCD34D), width: 1.5),
                      ),
                    ),
                    child: Text(
                      c.display,
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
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
