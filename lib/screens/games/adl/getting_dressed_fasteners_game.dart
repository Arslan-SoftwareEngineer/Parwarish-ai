import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

/// Self-Help Skills Game covering Intermediate Self-Help (1-5: Socks, Pants, Shirt, Coat, Shoes)
/// and Advanced Self-Help (2-4: Zippers, Buttons, Snaps).
class GettingDressedFastenersGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const GettingDressedFastenersGame({super.key, this.childId, this.isUrdu});

  @override
  State<GettingDressedFastenersGame> createState() => _GettingDressedFastenersGameState();
}

class _GettingDressedFastenersGameState extends State<GettingDressedFastenersGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  // Stage 0: Dressing sequence (Socks -> Pants -> Shirt -> Coat -> Shoes)
  // Stage 1: Buttons (tap 3 buttons to fasten shirt)
  // Stage 2: Zipper (slide slider up to 1.0 to zip coat)
  // Stage 3: Snaps (tap 2 snap fasteners to click shut)
  int _stageIndex = 0;
  final List<String> _wornClothes = [];
  final Set<int> _fastenedButtons = {};
  double _zipProgress = 0.0;
  final Set<int> _fastenedSnaps = {};
  String? _gentleHint;
  bool _isCompleted = false;

  static const List<Map<String, dynamic>> _dressingOrder = [
    {'id': 'socks', 'en': '1. Put on Socks', 'ur': '۱۔ جرابیں پہنیں', 'icon': Icons.snowshoeing_rounded, 'color': Color(0xFF06B6D4)},
    {'id': 'pants', 'en': '2. Put on Pants', 'ur': '۲۔ پتلون پہنیں', 'icon': Icons.accessibility_new_rounded, 'color': Color(0xFF2563EB)},
    {'id': 'shirt', 'en': '3. Put on Shirt', 'ur': '۳۔ شرٹ پہنیں', 'icon': Icons.checkroom_rounded, 'color': Color(0xFF10B981)},
    {'id': 'coat', 'en': '4. Put on Coat', 'ur': '۴۔ کوٹ پہنیں', 'icon': Icons.dry_cleaning_rounded, 'color': Color(0xFFF59E0B)},
    {'id': 'shoes', 'en': '5. Put on Shoes', 'ur': '۵۔ جوتے پہنیں', 'icon': Icons.ice_skating_rounded, 'color': Color(0xFFEC4899)},
  ];

  // Shuffled visual display so child chooses in order
  static const List<Map<String, dynamic>> _shuffledClothes = [
    {'id': 'shirt', 'en': 'Shirt', 'ur': 'شرٹ', 'icon': Icons.checkroom_rounded, 'color': Color(0xFF10B981)},
    {'id': 'socks', 'en': 'Socks', 'ur': 'جرابیں', 'icon': Icons.snowshoeing_rounded, 'color': Color(0xFF06B6D4)},
    {'id': 'shoes', 'en': 'Shoes', 'ur': 'جوتے', 'icon': Icons.ice_skating_rounded, 'color': Color(0xFFEC4899)},
    {'id': 'pants', 'en': 'Pants', 'ur': 'پتلون', 'icon': Icons.accessibility_new_rounded, 'color': Color(0xFF2563EB)},
    {'id': 'coat', 'en': 'Coat', 'ur': 'کوٹ', 'icon': Icons.dry_cleaning_rounded, 'color': Color(0xFFF59E0B)},
  ];

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakPrompt();
  }

  Future<void> _speakPrompt() async {
    final promptsEn = [
      'Let\'s get dressed in order! Socks, Pants, Shirt, Coat, and Shoes!',
      'Tap all 3 shirt buttons to button up!',
      'Slide the zipper all the way up to zip your coat!',
      'Press both snap fasteners until they click!',
    ];
    final promptsUr = [
      'ترتیب سے کپڑے پہنیں! جرابیں، پتلون، شرٹ، کوٹ، اور جوتے!',
      'شرٹ کے تینوں بٹن بند کرنے کے لیے دبائیں!',
      'کوٹ بند کرنے کے لیے زپ کو اوپر کھینچیں!',
      'دونوں اسنیپ بٹن دبا کر بند کریں!',
    ];
    if (_stageIndex < promptsEn.length) {
      await TtsService.instance.speak(
        _isUrdu ? promptsUr[_stageIndex] : promptsEn[_stageIndex],
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  void _onTapGarment(String id) {
    if (_isCompleted || _stageIndex != 0) return;
    final expected = _dressingOrder[_wornClothes.length];
    if (id == expected['id']) {
      HapticFeedback.lightImpact();
      setState(() {
        _wornClothes.add(id);
        _gentleHint = null;
      });
      TtsService.instance.speak(
        _isUrdu ? expected['ur'] as String : expected['en'] as String,
        langCode: _isUrdu ? 'ur' : 'en',
      );
      if (_wornClothes.length == _dressingOrder.length) {
        Future.delayed(const Duration(milliseconds: 600), () {
          if (!mounted) return;
          setState(() => _stageIndex = 1);
          _speakPrompt();
        });
      }
    } else {
      HapticFeedback.selectionClick();
      setState(() {
        _gentleHint = _isUrdu
            ? 'اگلا قدم: ${expected['ur']}'
            : 'Next step: ${expected['en']}!';
      });
    }
  }

  void _onTapButton(int idx) {
    if (_isCompleted || _stageIndex != 1) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _fastenedButtons.add(idx);
      _gentleHint = null;
    });
    if (_fastenedButtons.length >= 3) {
      TtsService.instance.speak(
        _isUrdu ? 'شاباش! بٹن بند ہو گئے!' : 'Great! Shirt buttons are all fastened!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        setState(() => _stageIndex = 2);
        _speakPrompt();
      });
    }
  }

  void _onZipChanged(double value) {
    if (_isCompleted || _stageIndex != 2) return;
    setState(() => _zipProgress = value);
    if (value >= 0.95) {
      HapticFeedback.mediumImpact();
      setState(() => _zipProgress = 1.0);
      TtsService.instance.speak(
        _isUrdu ? 'زپ بند ہو گئی!' : 'Zipper is all the way up!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      Future.delayed(const Duration(milliseconds: 600), () {
        if (!mounted) return;
        setState(() => _stageIndex = 3);
        _speakPrompt();
      });
    }
  }

  void _onTapSnap(int idx) {
    if (_isCompleted || _stageIndex != 3) return;
    HapticFeedback.heavyImpact();
    setState(() => _fastenedSnaps.add(idx));
    if (_fastenedSnaps.length >= 2) {
      TtsService.instance.speak(
        _isUrdu ? 'کلک! سب تیار ہو گیا!' : 'Snap! You are dressed and ready!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
      Future.delayed(const Duration(milliseconds: 600), _completeGame);
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Dress Up & Fasteners Pro',
      interactionType: 'touch_game',
      skillCategory: 'self_help_sensory',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    return CurriculumGameScaffold(
      title: _isUrdu ? 'کپڑے پہنیں اور بٹن لگائیں' : 'Dress Up & Fasteners Pro',
      categoryLabel: _isUrdu ? 'روزمرہ عادات • خود اعتمادی' : 'Daily Habits • Self-Help Skills',
      currentRound: _stageIndex + 1,
      totalRounds: 4,
      accentColor: const Color(0xFF10B981),
      backgroundColors: const [Color(0xFFECFDF5), Color(0xFFD1FAE5)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'خود کپڑے پہننے کا ہیرو!' : 'Dressing & Fasteners Pro!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakPrompt,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _buildCurrentStage(),
      ),
    );
  }

  Widget _buildCurrentStage() {
    switch (_stageIndex) {
      case 0:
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
                    _isUrdu
                        ? 'ترتیب: جرابیں → پتلون → شرٹ → کوٹ → جوتے'
                        : 'Order: Socks → Pants → Shirt → Coat → Shoes',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_wornClothes.length} / 5',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF059669)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._shuffledClothes.map((item) {
              final id = item['id'] as String;
              final color = item['color'] as Color;
              final worn = _wornClothes.contains(id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  key: Key('dress_item_$id'),
                  onTap: worn ? null : () => _onTapGarment(id),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: worn ? color.withValues(alpha: 0.14) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: color.withValues(alpha: 0.35), width: 1.5),
                      boxShadow: AppTheme.softCardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(item['icon'] as IconData, color: color, size: 30),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            _isUrdu ? item['ur'] as String : item['en'] as String,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                          ),
                        ),
                        if (worn) const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        );

      case 1:
        return Container(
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
                _isUrdu ? 'شرٹ کے ۳ بٹن بند کریں!' : 'Fasten All 3 Shirt Buttons!',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 20),
              ...List.generate(3, (idx) {
                final done = _fastenedButtons.contains(idx);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: SizedBox(
                    width: double.infinity,
                    height: 60,
                    child: ElevatedButton.icon(
                      key: Key('fastener_button_$idx'),
                      onPressed: done ? null : () => _onTapButton(idx),
                      icon: Icon(done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded),
                      label: Text(
                        done
                            ? (_isUrdu ? 'بٹن ${idx + 1} بند!' : 'Button ${idx + 1} Fastened!')
                            : (_isUrdu ? 'بٹن ${idx + 1} دبائیں' : 'Button ${idx + 1} — Tap to Fasten'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: done ? const Color(0xFF10B981) : const Color(0xFF0284C7),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        );

      case 2:
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              const Icon(Icons.dry_cleaning_rounded, size: 64, color: Color(0xFFF59E0B)),
              const SizedBox(height: 14),
              Text(
                _isUrdu ? 'زپ کو دائیں طرف کھینچ کر بند کریں!' : 'Slide the Zipper All the Way Up!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 18),
              Slider(
                key: const Key('fastener_zipper_slider'),
                value: _zipProgress,
                onChanged: _onZipChanged,
                activeColor: const Color(0xFF10B981),
                inactiveColor: const Color(0xFFE2E8F0),
              ),
              Text(
                '${(_zipProgress * 100).round()}%',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF059669)),
              ),
            ],
          ),
        );

      case 3:
      default:
        return Container(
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
                _isUrdu ? 'دونوں اسنیپ بٹن کلک کریں!' : 'Press Both Snaps Until They Click!',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(2, (idx) {
                  final snapped = _fastenedSnaps.contains(idx);
                  return ElevatedButton(
                    key: Key('fastener_snap_$idx'),
                    onPressed: snapped ? null : () => _onTapSnap(idx),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: snapped ? const Color(0xFF10B981) : const Color(0xFFEC4899),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(125, 95),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(snapped ? Icons.verified_rounded : Icons.touch_app_rounded, size: 32),
                        const SizedBox(height: 6),
                        Text(
                          snapped ? (_isUrdu ? 'کلک!' : 'SNAP!') : (_isUrdu ? 'دبائیں' : 'Press Snap'),
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        );
    }
  }
}
