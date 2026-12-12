import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _SentenceRound {
  final String skillTagEn;
  final String skillTagUr;
  final String questionEn;
  final String questionUr;
  final IconData visualIcon;
  final Color visualColor;
  final List<String> targetWordsEn;
  final List<String> targetWordsUr;
  final List<String> bankEn;
  final List<String> bankUr;
  final String hintEn;
  final String hintUr;

  const _SentenceRound({
    required this.skillTagEn,
    required this.skillTagUr,
    required this.questionEn,
    required this.questionUr,
    required this.visualIcon,
    required this.visualColor,
    required this.targetWordsEn,
    required this.targetWordsUr,
    required this.bankEn,
    required this.bankUr,
    required this.hintEn,
    required this.hintUr,
  });
}

/// Expressive Language Sentence Builder covering mands ("I want..."),
/// simple sentences ("I see...", "It's a..."), object functions, pronouns,
/// verb tense, and asserting "I don't know" on unfamiliar items.
class ExpressiveSentenceBuilderGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const ExpressiveSentenceBuilderGame({super.key, this.childId, this.isUrdu});

  @override
  State<ExpressiveSentenceBuilderGame> createState() => _ExpressiveSentenceBuilderGameState();
}

class _ExpressiveSentenceBuilderGameState extends State<ExpressiveSentenceBuilderGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  int _roundIndex = 0;
  final List<String> _chosenWords = [];
  String? _gentleHint;
  bool _isCompleted = false;

  static const List<_SentenceRound> _rounds = [
    // 1. Mand Requesting in a sentence (Maurice p. 91)
    _SentenceRound(
      skillTagEn: 'Request in a Sentence',
      skillTagUr: 'جملے میں مانگنا',
      questionEn: 'What do you want?',
      questionUr: 'آپ کو کیا چاہیے؟',
      visualIcon: Icons.sports_soccer_rounded,
      visualColor: Color(0xFF2563EB),
      targetWordsEn: ['I', 'want', 'ball'],
      targetWordsUr: ['مجھے', 'گیند', 'چاہیے'],
      bankEn: ['ball', 'I', 'want', 'shoe'],
      bankUr: ['چاہیے', 'مجھے', 'گیند', 'جوتا'],
      hintEn: 'Start with "I", then "want", then "ball".',
      hintUr: 'پہلے "مجھے"، پھر "گیند"، پھر "چاہیے" چنیں۔',
    ),
    // 2. Simple Sentence "I see a..."
    _SentenceRound(
      skillTagEn: 'Simple Sentence',
      skillTagUr: 'آسان جملہ',
      questionEn: 'Tell me what you see!',
      questionUr: 'بتائیں آپ کیا دیکھ رہے ہیں!',
      visualIcon: Icons.pets_rounded,
      visualColor: Color(0xFFF59E0B),
      targetWordsEn: ['I', 'see', 'cat'],
      targetWordsUr: ['میں', 'بلی', 'دیکھتا ہوں'],
      bankEn: ['see', 'cat', 'I', 'cup'],
      bankUr: ['بلی', 'میں', 'دیکھتا ہوں', 'پیالی'],
      hintEn: 'Build: "I see cat"!',
      hintUr: 'جملہ بنائیں: "میں بلی دیکھتا ہوں"!',
    ),
    // 3. Object Function (Maurice p. 87)
    _SentenceRound(
      skillTagEn: 'Label Object Function',
      skillTagUr: 'چیز کا کام بتائیں',
      questionEn: 'What do you do with a pencil?',
      questionUr: 'آپ پنسل سے کیا کرتے ہیں؟',
      visualIcon: Icons.edit_rounded,
      visualColor: Color(0xFF10B981),
      targetWordsEn: ['I', 'write', 'with pencil'],
      targetWordsUr: ['میں', 'پنسل سے', 'لکھتا ہوں'],
      bankEn: ['write', 'I', 'eat', 'with pencil'],
      bankUr: ['لکھتا ہوں', 'میں', 'پنسل سے', 'سوتا ہوں'],
      hintEn: 'We write with a pencil!',
      hintUr: 'ہم پنسل سے لکھتے ہیں!',
    ),
    // 4. Pronouns & Verb Tense
    _SentenceRound(
      skillTagEn: 'Pronoun & Action',
      skillTagUr: 'ضمیر اور عمل',
      questionEn: 'What is she doing right now?',
      questionUr: 'وہ ابھی کیا کر رہی ہے؟',
      visualIcon: Icons.menu_book_rounded,
      visualColor: Color(0xFF8B5CF6),
      targetWordsEn: ['She', 'is', 'reading'],
      targetWordsUr: ['وہ', 'کتاب', 'پڑھ رہی ہے'],
      bankEn: ['reading', 'She', 'is', 'sleeping'],
      bankUr: ['پڑھ رہی ہے', 'وہ', 'کتاب', 'کھیل'],
      hintEn: 'Tap "She", then "is", then "reading".',
      hintUr: '"وہ"، پھر "کتاب"، پھر "پڑھ رہی ہے" چنیں۔',
    ),
    // 5. "I don't know" discrimination (Intermediate #14 / Advanced #1)
    _SentenceRound(
      skillTagEn: 'Unknown Object Honesty',
      skillTagUr: 'انجان چیز پر ایمانداری',
      questionEn: 'What is this mystery space gadget called?',
      questionUr: 'اس انجان خلائی آلے کا نام کیا ہے؟',
      visualIcon: Icons.help_outline_rounded,
      visualColor: Color(0xFFEC4899),
      targetWordsEn: ['I', "don't", 'know'],
      targetWordsUr: ['مجھے', 'نہیں', 'معلوم'],
      bankEn: ["don't", 'know', 'I', 'banana'],
      bankUr: ['نہیں', 'معلوم', 'مجھے', 'کیلا'],
      hintEn: 'When we have never seen something, it is great to say "I don\'t know"!',
      hintUr: 'جب کوئی چیز انجان ہو تو "مجھے نہیں معلوم" کہنا بہت اچھی بات ہے!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakQuestion();
  }

  Future<void> _speakQuestion() async {
    if (_roundIndex >= _rounds.length) return;
    final r = _rounds[_roundIndex];
    await TtsService.instance.speak(
      _isUrdu ? r.questionUr : r.questionEn,
      langCode: _isUrdu ? 'ur' : 'en',
    );
  }

  void _onTapWord(String word) {
    if (_isCompleted) return;
    final r = _rounds[_roundIndex];
    final target = _isUrdu ? r.targetWordsUr : r.targetWordsEn;

    if (_chosenWords.length >= target.length) return;

    final expectedNext = target[_chosenWords.length];
    if (word == expectedNext) {
      HapticFeedback.lightImpact();
      TtsService.instance.speak(word, langCode: _isUrdu ? 'ur' : 'en');
      setState(() {
        _chosenWords.add(word);
        _gentleHint = null;
      });

      if (_chosenWords.length == target.length) {
        final fullSentence = _chosenWords.join(' ');
        TtsService.instance.speak(fullSentence, langCode: _isUrdu ? 'ur' : 'en');
        Future.delayed(const Duration(milliseconds: 900), () {
          if (!mounted) return;
          if (_roundIndex < _rounds.length - 1) {
            setState(() {
              _roundIndex++;
              _chosenWords.clear();
              _gentleHint = null;
            });
            _speakQuestion();
          } else {
            _completeGame();
          }
        });
      }
    } else {
      HapticFeedback.selectionClick();
      setState(() {
        _gentleHint = _isUrdu ? r.hintUr : r.hintEn;
      });
      TtsService.instance.speak(
        _isUrdu ? 'پہلے "$expectedNext" چنیں' : 'Try "$expectedNext" next!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Sentence & Request Studio',
      interactionType: 'voice',
      skillCategory: 'expressive_language',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _rounds[_roundIndex];
    final target = _isUrdu ? r.targetWordsUr : r.targetWordsEn;
    final bank = _isUrdu ? r.bankUr : r.bankEn;

    return CurriculumGameScaffold(
      title: _isUrdu ? 'جملے بنائیں اور بولیں' : 'Sentence & Request Studio',
      categoryLabel: _isUrdu ? 'بولیں اور جملے بنائیں • زبان' : 'Talk & Build Words • Expressive Language',
      currentRound: _roundIndex + 1,
      totalRounds: _rounds.length,
      accentColor: const Color(0xFF7C3AED),
      backgroundColors: const [Color(0xFFF5F3FF), Color(0xFFEDE9FE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'شاندار جملے بنائے!' : 'Sentence Builder Superstar!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakQuestion,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            // Visual Stimulus + Prompt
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
                      color: const Color(0xFFEDE9FE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isUrdu ? r.skillTagUr : r.skillTagEn,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF6D28D9),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: r.visualColor.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(r.visualIcon, color: r.visualColor, size: 46),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isUrdu ? r.questionUr : r.questionEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Sentence Strip (Slots)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFDDD6FE), width: 2),
              ),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 10,
                runSpacing: 10,
                children: List.generate(target.length, (idx) {
                  final filled = idx < _chosenWords.length;
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: filled ? const Color(0xFF7C3AED) : const Color(0xFFF5F3FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: filled ? const Color(0xFF7C3AED) : const Color(0xFFC4B5FD),
                      ),
                    ),
                    child: Text(
                      filled ? _chosenWords[idx] : '___',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: filled ? Colors.white : const Color(0xFF8B5CF6),
                      ),
                    ),
                  );
                }),
              ),
            ),

            const SizedBox(height: 20),

            // Word Tile Bank
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: bank.map((word) {
                final alreadyUsedCount = _chosenWords.where((w) => w == word).length;
                final totalInBank = target.where((w) => w == word).length;
                final isUsed = totalInBank > 0 && alreadyUsedCount >= totalInBank;

                return ElevatedButton(
                  key: Key('sentence_word_${word.replaceAll(' ', '_')}'),
                  onPressed: isUsed ? null : () => _onTapWord(word),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isUsed ? Colors.grey.shade200 : Colors.white,
                    foregroundColor: AppTheme.childPrimaryDark,
                    elevation: isUsed ? 0 : 4,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: isUsed ? Colors.grey.shade300 : const Color(0xFFA78BFA),
                        width: 1.5,
                      ),
                    ),
                  ),
                  child: Text(
                    word,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
