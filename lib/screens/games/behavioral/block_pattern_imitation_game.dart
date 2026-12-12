import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../services/localization_service.dart';
import '../../../services/tts_service.dart';
import '../../../theme/app_theme.dart';
import '../curriculum_game_shell.dart';

class _BlockPatternRound {
  final String titleEn;
  final String titleUr;
  final List<Color?> targetGrid; // 4 cells in a 2x2 grid

  const _BlockPatternRound({
    required this.titleEn,
    required this.titleUr,
    required this.targetGrid,
  });
}

/// Imitation Skills Game (Maurice p. 105 "Imitates Block Patterns" + Action-Sound Sequences).
/// Progresses from 1-block -> 2-block -> 3-block -> 4-block pattern constructions,
/// followed by an Action + Sound imitation sequence!
class BlockPatternImitationGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const BlockPatternImitationGame({super.key, this.childId, this.isUrdu});

  @override
  State<BlockPatternImitationGame> createState() => _BlockPatternImitationGameState();
}

class _BlockPatternImitationGameState extends State<BlockPatternImitationGame> {
  late String _activeChildId;
  late bool _isUrdu;
  final DateTime _startTime = DateTime.now();

  static const Color _blue = Color(0xFF2563EB);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _green = Color(0xFF10B981);
  static const Color _pink = Color(0xFFEC4899);

  static const List<_BlockPatternRound> _blockRounds = [
    _BlockPatternRound(
      titleEn: '1-Block Placement: "Build this!"',
      titleUr: '۱ بلاک رکھیں: "یہ بنائیں!"',
      targetGrid: [_blue, null, null, null],
    ),
    _BlockPatternRound(
      titleEn: '2-Block Tower: "Build this!"',
      titleUr: '۲ بلاکس کی ترتیب: "یہ بنائیں!"',
      targetGrid: [_amber, null, _blue, null],
    ),
    _BlockPatternRound(
      titleEn: '3-Block Corner: "Build this!"',
      titleUr: '۳ بلاکس کا ڈیزائن: "یہ بنائیں!"',
      targetGrid: [_green, _pink, _blue, null],
    ),
    _BlockPatternRound(
      titleEn: '4-Block Mosaic: "Build this!"',
      titleUr: '۴ بلاکس کا مکمل ڈیزائن!',
      targetGrid: [_blue, _amber, _green, _pink],
    ),
  ];

  // Action-sound imitation finale
  static const List<Map<String, dynamic>> _actionSounds = [
    {'id': 'clap', 'en': 'Clap! (Clap-Clap)', 'ur': 'تالی بجائیں!', 'icon': Icons.front_hand_rounded, 'color': Color(0xFFF59E0B)},
    {'id': 'stomp', 'en': 'Stomp! (Boom-Boom)', 'ur': 'پاؤں ماریں! (دھم)', 'icon': Icons.directions_walk_rounded, 'color': Color(0xFF2563EB)},
    {'id': 'wave', 'en': 'Wave! (Hello!)', 'ur': 'ہاتھ ہلائیں! (ہیلو)', 'icon': Icons.waving_hand_rounded, 'color': Color(0xFF10B981)},
  ];

  int _stageIndex = 0; // 0..3 = block rounds, 4 = action-sound imitation
  Color _selectedBrush = _blue;
  final List<Color?> _childGrid = [null, null, null, null];
  final List<String> _echoedActions = [];
  String? _gentleHint;
  bool _isCompleted = false;

  @override
  void initState() {
    super.initState();
    _activeChildId = widget.childId ?? 'child_demo_01';
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakPrompt();
  }

  Future<void> _speakPrompt() async {
    if (_stageIndex < _blockRounds.length) {
      final r = _blockRounds[_stageIndex];
      await TtsService.instance.speak(
        _isUrdu ? r.titleUr : r.titleEn,
        langCode: _isUrdu ? 'ur' : 'en',
      );
    } else {
      await TtsService.instance.speak(
        _isUrdu
            ? 'اب آواز کے ساتھ نقل کریں: پہلے تالی، پھر پاؤں، پھر ہاتھ ہلائیں!'
            : 'Do this with sounds! Tap Clap, then Stomp, then Wave!',
        langCode: _isUrdu ? 'ur' : 'en',
      );
    }
  }

  void _onTapCell(int cellIdx) {
    if (_isCompleted || _stageIndex >= _blockRounds.length) return;
    final target = _blockRounds[_stageIndex].targetGrid;
    final expectedColor = target[cellIdx];

    if (expectedColor == null) {
      HapticFeedback.selectionClick();
      setState(() {
        _gentleHint = _isUrdu ? 'یہ خانہ خالی رہنے دیں!' : 'Leave this empty square blank!';
      });
      return;
    }

    if (_selectedBrush == expectedColor) {
      HapticFeedback.lightImpact();
      setState(() {
        _childGrid[cellIdx] = _selectedBrush;
        _gentleHint = null;
      });
      _checkBlockRoundComplete();
    } else {
      HapticFeedback.selectionClick();
      setState(() {
        _selectedBrush = expectedColor;
        _gentleHint = _isUrdu
            ? 'ہم نے اوپر سے درست رنگ منتخب کر دیا ہے، اب دوبارہ ٹیپ کریں!'
            : 'Match the model color above — we selected the matching block for you!';
      });
    }
  }

  void _checkBlockRoundComplete() {
    final target = _blockRounds[_stageIndex].targetGrid;
    for (int i = 0; i < 4; i++) {
      if (_childGrid[i] != target[i]) return;
    }

    TtsService.instance.speak(
      _isUrdu ? 'شاباش! بالکل ایک جیسا بنایا!' : 'Awesome match! You built it just like the model!',
      langCode: _isUrdu ? 'ur' : 'en',
    );

    Future.delayed(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() {
        _stageIndex++;
        _childGrid.fillRange(0, 4, null);
        _gentleHint = null;
      });
      _speakPrompt();
    });
  }

  void _onTapActionSound(String id) {
    if (_isCompleted || _stageIndex != _blockRounds.length) return;
    final expectedId = _actionSounds[_echoedActions.length]['id'] as String;
    if (id == expectedId) {
      HapticFeedback.mediumImpact();
      final item = _actionSounds[_echoedActions.length];
      TtsService.instance.speak(
        _isUrdu ? item['ur'] as String : item['en'] as String,
        langCode: _isUrdu ? 'ur' : 'en',
      );
      setState(() {
        _echoedActions.add(id);
        _gentleHint = null;
      });
      if (_echoedActions.length == _actionSounds.length) {
        Future.delayed(const Duration(milliseconds: 700), _completeGame);
      }
    } else {
      HapticFeedback.selectionClick();
      final nextItem = _actionSounds[_echoedActions.length];
      setState(() {
        _gentleHint = _isUrdu
            ? 'اگلی حرکت: ${nextItem['ur']}'
            : 'Next imitation: ${nextItem['en']}';
      });
    }
  }

  Future<void> _completeGame() async {
    setState(() => _isCompleted = true);
    await logCurriculumGameActivity(
      childId: _activeChildId,
      moduleName: 'Copy the Block Builder',
      interactionType: 'touch_game',
      skillCategory: 'imitation_attending',
      startTime: _startTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalStages = _blockRounds.length + 1;

    return CurriculumGameScaffold(
      title: _isUrdu ? 'بلاکس اور حرکات کی نقل' : 'Copy the Block Builder',
      categoryLabel: _isUrdu ? 'دیکھیں اور نقل کریں • رویہ کی مہارت' : 'Look & Copy • Imitation Skills',
      currentRound: _stageIndex + 1,
      totalRounds: totalStages,
      accentColor: const Color(0xFF0EA5E9),
      backgroundColors: const [Color(0xFFF0F9FF), Color(0xFFE0F2FE)],
      isUrdu: _isUrdu,
      isCompleted: _isCompleted,
      completionTitle: _isUrdu ? 'نقل کرنے کا چیمپئن!' : 'Imitation Builder Champion!',
      gentleHint: _gentleHint,
      onSpeakPrompt: _speakPrompt,
      onContinue: () => Navigator.of(context).pop(true),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: _stageIndex < _blockRounds.length ? _buildBlockStage(_blockRounds[_stageIndex]) : _buildActionSoundStage(),
      ),
    );
  }

  Widget _buildBlockStage(_BlockPatternRound round) {
    final palette = [_blue, _amber, _green, _pink];

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: AppTheme.softCardShadow,
          ),
          child: Column(
            children: [
              Text(
                _isUrdu ? round.titleUr : round.titleEn,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Model Grid
                  Column(
                    children: [
                      Text(
                        _isUrdu ? 'ماڈل' : 'Model',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      _buildGrid(round.targetGrid, interactive: false),
                    ],
                  ),
                  const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0EA5E9), size: 32),
                  // Child Grid
                  Column(
                    children: [
                      Text(
                        _isUrdu ? 'آپ بنائیں' : 'Your Build',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0284C7)),
                      ),
                      const SizedBox(height: 8),
                      _buildGrid(_childGrid, interactive: true),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          _isUrdu ? 'بلاک کا رنگ چنیں:' : 'Pick a Block Color:',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: palette.asMap().entries.map((entry) {
            final color = entry.value;
            final isSelected = _selectedBrush == color;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: GestureDetector(
                key: Key('block_color_${entry.key}'),
                onTap: () => setState(() => _selectedBrush = color),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isSelected ? const Color(0xFF0F172A) : Colors.white,
                      width: isSelected ? 4 : 2,
                    ),
                    boxShadow: AppTheme.softCardShadow,
                  ),
                  child: isSelected ? const Icon(Icons.check_rounded, color: Colors.white) : null,
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildGrid(List<Color?> cells, {required bool interactive}) {
    return Container(
      width: 126,
      height: 126,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
        ),
        itemCount: 4,
        itemBuilder: (context, idx) {
          final color = cells[idx];
          return GestureDetector(
            key: interactive ? Key('block_cell_$idx') : null,
            onTap: interactive ? () => _onTapCell(idx) : null,
            child: Container(
              decoration: BoxDecoration(
                color: color ?? Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: color != null ? Colors.black12 : const Color(0xFFCBD5E1),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildActionSoundStage() {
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
                _isUrdu ? 'آواز کے ساتھ ترتیب کی نقل کریں!' : 'Imitate Actions Paired with Sounds!',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${_echoedActions.length} / ${_actionSounds.length}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0284C7)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        ..._actionSounds.map((item) {
          final id = item['id'] as String;
          final color = item['color'] as Color;
          final done = _echoedActions.contains(id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              key: Key('action_sound_$id'),
              onTap: done ? null : () => _onTapActionSound(id),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: done ? color.withValues(alpha: 0.14) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: color.withValues(alpha: 0.4), width: 1.5),
                  boxShadow: AppTheme.softCardShadow,
                ),
                child: Row(
                  children: [
                    Icon(item['icon'] as IconData, color: color, size: 34),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        _isUrdu ? item['ur'] as String : item['en'] as String,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textPrimary),
                      ),
                    ),
                    if (done) const Icon(Icons.check_circle_rounded, color: Color(0xFF10B981)),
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
