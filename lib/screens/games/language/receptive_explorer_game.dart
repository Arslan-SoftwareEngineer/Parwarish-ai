import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _ReceptiveOption {
  final String id;
  final String labelEn;
  final String labelUr;
  final IconData icon;
  final Color color;

  const _ReceptiveOption({
    required this.id,
    required this.labelEn,
    required this.labelUr,
    required this.icon,
    required this.color,
  });
}

class _ReceptivePrompt {
  final String badgeEn;
  final String badgeUr;
  final String promptEn;
  final String promptUr;
  final String hintEn;
  final String hintUr;
  final String correctId;
  final List<_ReceptiveOption> options;

  const _ReceptivePrompt({
    required this.badgeEn,
    required this.badgeUr,
    required this.promptEn,
    required this.promptUr,
    required this.hintEn,
    required this.hintUr,
    required this.correctId,
    required this.options,
  });
}

/// Interactive Receptive Language Explorer covering rooms, community helpers,
/// object functions, prepositions, attributes, and exclusion (what does not belong).
class ReceptiveExplorerGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const ReceptiveExplorerGame({super.key, this.childId, this.isUrdu});

  @override
  State<ReceptiveExplorerGame> createState() => _ReceptiveExplorerGameState();
}

class _ReceptiveExplorerGameState extends State<ReceptiveExplorerGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  int _roundIndex = 0;
  String? _gentleHint;
  String? _highlightedId;
  bool _isCompleted = false;

  static const List<_ReceptivePrompt> _rounds = [
    // 1. Rooms
    _ReceptivePrompt(
      badgeEn: 'Rooms in Home',
      badgeUr: 'گھر کے کمرے',
      promptEn: 'Where do we cook tasty food? Point to the Kitchen!',
      promptUr: 'ہم مزیدار کھانا کہاں پکاتے ہیں؟ کچن پر ٹیپ کریں!',
      hintEn: 'Look for the stove and cooking pot!',
      hintUr: 'چولہے اور برتن والی تصویر دیکھیں!',
      correctId: 'kitchen',
      options: [
        _ReceptiveOption(id: 'kitchen', labelEn: 'Kitchen', labelUr: 'کچن', icon: Icons.soup_kitchen_rounded, color: Color(0xFFF59E0B)),
        _ReceptiveOption(id: 'bedroom', labelEn: 'Bedroom', labelUr: 'سونے کا کمرہ', icon: Icons.bed_rounded, color: Color(0xFF6366F1)),
        _ReceptiveOption(id: 'bathroom', labelEn: 'Bathroom', labelUr: 'باتھ روم', icon: Icons.bathtub_rounded, color: Color(0xFF06B6D4)),
      ],
    ),
    // 2. Object Function (Maurice p. 87)
    _ReceptivePrompt(
      badgeEn: 'Object Function',
      badgeUr: 'چیزوں کا استعمال',
      promptEn: 'What do you use to cut paper safely?',
      promptUr: 'کاغذ کاٹنے کے لیے ہم کیا استعمال کرتے ہیں؟',
      hintEn: 'Snip, snip! It has two handles.',
      hintUr: 'کَٹ کَٹ! یہ قینچی ہے۔',
      correctId: 'scissors',
      options: [
        _ReceptiveOption(id: 'cup', labelEn: 'Cup', labelUr: 'پیالی', icon: Icons.local_cafe_rounded, color: Color(0xFF3B82F6)),
        _ReceptiveOption(id: 'scissors', labelEn: 'Scissors', labelUr: 'قینچی', icon: Icons.content_cut_rounded, color: Color(0xFFEC4899)),
        _ReceptiveOption(id: 'pillow', labelEn: 'Pillow', labelUr: 'تکیہ', icon: Icons.airline_seat_individual_suite_rounded, color: Color(0xFF8B5CF6)),
      ],
    ),
    // 3. Community Helpers
    _ReceptivePrompt(
      badgeEn: 'Community Helpers',
      badgeUr: 'معاشرے کے مددگار',
      promptEn: 'Who helps us when we feel sick and checks our heartbeat?',
      promptUr: 'جب طبیعت ٹھیک نہ ہو تو کون ہماری مدد کرتا ہے؟',
      hintEn: 'They wear a coat and have a medical bag!',
      hintUr: 'ان کے پاس علاج کا بیگ ہوتا ہے!',
      correctId: 'doctor',
      options: [
        _ReceptiveOption(id: 'firefighter', labelEn: 'Firefighter', labelUr: 'فائر فائٹر', icon: Icons.local_fire_department_rounded, color: Color(0xFFEF4444)),
        _ReceptiveOption(id: 'doctor', labelEn: 'Doctor', labelUr: 'ڈاکٹر', icon: Icons.medical_services_rounded, color: Color(0xFF10B981)),
        _ReceptiveOption(id: 'baker', labelEn: 'Baker', labelUr: 'نانبائی', icon: Icons.bakery_dining_rounded, color: Color(0xFFF59E0B)),
      ],
    ),
    // 4. Prepositions
    _ReceptivePrompt(
      badgeEn: 'Prepositions',
      badgeUr: 'مکانی الفاظ',
      promptEn: 'Find the ball that is UNDER the box!',
      promptUr: 'وہ گیند ڈھونڈیں جو ڈبے کے نیچے ہے!',
      hintEn: 'Look below the box, not on top or inside.',
      hintUr: 'ڈبے کے بالکل نیچے دیکھیں!',
      correctId: 'under',
      options: [
        _ReceptiveOption(id: 'on', labelEn: 'On Top', labelUr: 'اوپر', icon: Icons.vertical_align_top_rounded, color: Color(0xFF0284C7)),
        _ReceptiveOption(id: 'in', labelEn: 'Inside', labelUr: 'اندر', icon: Icons.move_to_inbox_rounded, color: Color(0xFF8B5CF6)),
        _ReceptiveOption(id: 'under', labelEn: 'Under', labelUr: 'نیچے', icon: Icons.vertical_align_bottom_rounded, color: Color(0xFF10B981)),
      ],
    ),
    // 5. Exclusion / What does not belong (Advanced Receptive #7)
    _ReceptivePrompt(
      badgeEn: 'Does Not Belong',
      badgeUr: 'الگ چیز پہچانیں',
      promptEn: 'Three are fruits to eat. Which one does NOT belong?',
      promptUr: 'ان میں سے کون سی چیز پھل نہیں ہے؟',
      hintEn: 'You wear this on your feet, you do not eat it!',
      hintUr: 'یہ کھانے کی چیز نہیں، پاؤں میں پہننے کی چیز ہے!',
      correctId: 'shoe',
      options: [
        _ReceptiveOption(id: 'apple', labelEn: 'Apple', labelUr: 'سیب', icon: Icons.apple_rounded, color: Color(0xFFEF4444)),
        _ReceptiveOption(id: 'shoe', labelEn: 'Shoe', labelUr: 'جوتا', icon: Icons.ice_skating_rounded, color: Color(0xFF2563EB)),
        _ReceptiveOption(id: 'banana', labelEn: 'Mango', labelUr: 'آم', icon: Icons.eco_rounded, color: Color(0xFFF59E0B)),
      ],
    ),
    // 6. Described Object
    _ReceptivePrompt(
      badgeEn: 'Listen to Clues',
      badgeUr: 'اشاروں سے پہچانیں',
      promptEn: 'I am round, bright, and shine high in the daytime sky. What am I?',
      promptUr: 'میں گول اور روشن ہوں اور دن کے وقت آسمان پر چمکتا ہوں۔ میں کیا ہوں؟',
      hintEn: 'It feels warm and yellow!',
      hintUr: 'یہ پیلا اور گرم ہوتا ہے!',
      correctId: 'sun',
      options: [
        _ReceptiveOption(id: 'sun', labelEn: 'Sun', labelUr: 'سورج', icon: Icons.wb_sunny_rounded, color: Color(0xFFF59E0B)),
        _ReceptiveOption(id: 'moon', labelEn: 'Moon', labelUr: 'چاند', icon: Icons.nightlight_round, color: Color(0xFF6366F1)),
        _ReceptiveOption(id: 'cloud', labelEn: 'Rain Cloud', labelUr: 'بادل', icon: Icons.cloud_rounded, color: Color(0xFF0EA5E9)),
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakCurrentPrompt();
  }

  Future<void> _speakCurrentPrompt() async {
    if (_roundIndex >= _rounds.length) return;
    final r = _rounds[_roundIndex];
    await TtsService.instance.speak(
      _isUrdu ? r.promptUr : r.promptEn,
      langCode: _isUrdu ? 'ur' : 'en',
    );
  }

  void _onSelectOption(_ReceptiveOption option) {
    if (_isCompleted) return;
    final current = _rounds[_roundIndex];

    if (option.id == current.correctId) {
      HapticFeedback.mediumImpact();
      final label = _isUrdu ? option.labelUr : option.labelEn;
      TtsService.instance.speak(
        _isUrdu ? 'شاباش! $label بالکل درست ہے!' : 'Awesome! $label is right!',
        langCode: _isUrdu ? 'ur' : 'en',
      );

      setState(() {
        _gentleHint = null;
        _highlightedId = null;
        if (_roundIndex < _rounds.length - 1) {
          _roundIndex++;
          Future.delayed(const Duration(milliseconds: 500), _speakCurrentPrompt);
        } else {
          _completeGame();
        }
      });
    } else {
      HapticFeedback.selectionClick();
      setState(() {
        _gentleHint = _isUrdu ? current.hintUr : current.hintEn;
        _highlightedId = current.correctId;
      });
      TtsService.instance.speak(
        _isUrdu ? current.hintUr : current.hintEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Room & Helper Finder',
      interactionType: 'touch_game',
      skillCategory: 'receptive_language',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = _rounds[_roundIndex];

    return CurriculumGameScaffold(
      title: _isUrdu ? 'کمرے، مددگار اور الفاظ' : 'Room & Helper Finder',
      categoryLabel: _isUrdu ? 'سنیں اور ڈھونڈیں • زبان' : 'Listen & Find • Receptive Language',
      currentRound: _roundIndex + 1,
      totalRounds: _rounds.length,
      accentColor: const Color(0xFF2563EB),
      backgroundColors: const [Color(0xFFEFF6FF), Color(0xFFDBEAFE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'کمرے، مددگار اور الفاظ مکمل!' : 'Room & Helper Finder Complete!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakCurrentPrompt,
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
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      _isUrdu ? current.badgeUr : current.badgeEn,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1D4ED8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _isUrdu ? current.promptUr : current.promptEn,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.textPrimary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            ...current.options.map((option) {
              final isPrompted = _highlightedId == option.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: Key('receptive_option_${option.id}'),
                    onTap: () => _onSelectOption(option),
                    borderRadius: BorderRadius.circular(22),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: isPrompted ? const Color(0xFFF59E0B) : option.color.withValues(alpha: 0.25),
                          width: isPrompted ? 3 : 1.5,
                        ),
                        boxShadow: AppTheme.softCardShadow,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: option.color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(option.icon, color: option.color, size: 32),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              _isUrdu ? option.labelUr : option.labelEn,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          Icon(Icons.touch_app_rounded, color: option.color.withValues(alpha: 0.6)),
                        ],
                      ),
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
