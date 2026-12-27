import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../curriculum_game_shell.dart';
import 'package:flutter/services.dart';
import '../../../services/tts_service.dart';
import '../../../services/localization_service.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/celebration_overlay.dart';

class ShadowMatchItem {
  final String id;
  final String titleEn;
  final String titleUr;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;

  const ShadowMatchItem({
    required this.id,
    required this.titleEn,
    required this.titleUr,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,
  });
}

class ShadowMatchGame extends StatefulWidget {
  final String? childId;
  final bool? isUrdu;

  const ShadowMatchGame({
    super.key,
    this.childId,
    this.isUrdu,
  });

  @override
  State<ShadowMatchGame> createState() => _ShadowMatchGameState();
}

class _ShadowMatchGameState extends State<ShadowMatchGame> {
  late bool _isUrdu;

  static const List<List<ShadowMatchItem>> _allRounds = [
    // Round 1: Everyday items
    [
      ShadowMatchItem(
        id: 'cup',
        titleEn: 'Cup',
        titleUr: 'پیالی',
        icon: Icons.local_cafe_rounded,
        primaryColor: Color(0xFFEF4444),
        secondaryColor: Color(0xFFF87171),
      ),
      ShadowMatchItem(
        id: 'shoe',
        titleEn: 'Shoe',
        titleUr: 'جوتا',
        icon: Icons.roller_skating_rounded,
        primaryColor: Color(0xFF2563EB),
        secondaryColor: Color(0xFF60A5FA),
      ),
      ShadowMatchItem(
        id: 'banana',
        titleEn: 'Banana',
        titleUr: 'کیلا',
        icon: Icons.wb_sunny_rounded,
        primaryColor: Color(0xFFEAB308),
        secondaryColor: Color(0xFFFDE047),
      ),
    ],
    // Round 2: Fun & Wonder
    [
      ShadowMatchItem(
        id: 'car',
        titleEn: 'Car',
        titleUr: 'گاڑی',
        icon: Icons.directions_car_rounded,
        primaryColor: Color(0xFF10B981),
        secondaryColor: Color(0xFF34D399),
      ),
      ShadowMatchItem(
        id: 'star',
        titleEn: 'Star',
        titleUr: 'ستارہ',
        icon: Icons.star_rounded,
        primaryColor: Color(0xFFF59E0B),
        secondaryColor: Color(0xFFFCD34D),
      ),
      ShadowMatchItem(
        id: 'butterfly',
        titleEn: 'Butterfly',
        titleUr: 'تتلی',
        icon: Icons.flutter_dash_rounded,
        primaryColor: Color(0xFF8B5CF6),
        secondaryColor: Color(0xFFA78BFA),
      ),
    ],
    // Round 3: Sky & Play
    [
      ShadowMatchItem(
        id: 'airplane',
        titleEn: 'Airplane',
        titleUr: 'ہوائی جہاز',
        icon: Icons.airplanemode_active_rounded,
        primaryColor: Color(0xFF0284C7),
        secondaryColor: Color(0xFF38BDF8),
      ),
      ShadowMatchItem(
        id: 'apple',
        titleEn: 'Apple',
        titleUr: 'سیب',
        icon: Icons.apple_rounded,
        primaryColor: Color(0xFFDC2626),
        secondaryColor: Color(0xFFEF4444),
      ),
      ShadowMatchItem(
        id: 'teddy',
        titleEn: 'Teddy',
        titleUr: 'ٹیڈی بیئر',
        icon: Icons.pets_rounded,
        primaryColor: Color(0xFFD97706),
        secondaryColor: Color(0xFFFBBF24),
      ),
    ],
  ];

  int _currentRound = 0; // 0, 1, 2
  List<ShadowMatchItem> get _items => _allRounds[_currentRound];

  // Scramble shadows so they are never directly opposite matching item
  List<ShadowMatchItem> get _shuffledShadows {
    if (_items.length < 3) return _items;
    return [_items[2], _items[0], _items[1]];
  }

  final Set<String> _matchedIds = {};
  String? _selectedSourceId;
  String? _wobbleId;
  bool _isCompleted = false;

  Timer? _wobbleTimer;

  @override
  void initState() {
    super.initState();
    _isUrdu = widget.isUrdu ?? LocalizationService.instance.isUrdu;
    _speakInstruction();
  }

  @override
  void dispose() {
    _wobbleTimer?.cancel();
    super.dispose();
  }

  Future<void> _speakInstruction() async {
    if (!mounted) return;
    final text = _isUrdu
        ? 'چیزوں کو ان کے کالے سائے سے ملائیں!'
        : 'Drag or tap each item to match its dark shadow!';
    await TtsService.instance.speak(text, langCode: _isUrdu ? 'ur' : 'en');
  }

  void _onMatch(ShadowMatchItem source, ShadowMatchItem target) {
    if (_matchedIds.contains(source.id) || _isCompleted) return;

    if (source.id == target.id) {
      HapticFeedback.mediumImpact();
      setState(() {
        _matchedIds.add(source.id);
        _selectedSourceId = null;
        _wobbleId = null;
      });

      final itemName = _isUrdu ? source.titleUr : source.titleEn;
      final praise = _isUrdu ? 'شاباش! $itemName کا سایہ مل گیا!' : 'Matched! You found the shadow for $itemName!';
      TtsService.instance.speak(praise, langCode: _isUrdu ? 'ur' : 'en');

      if (_matchedIds.length >= _items.length) {
        _triggerCompletion();
      }
    } else {
      HapticFeedback.lightImpact();
      ActivityResult.miss();
      setState(() {
        _wobbleId = source.id;
      });

      final hint = _isUrdu ? 'یہ صحیح سایہ نہیں ہے، دوبارہ کوشش کریں!' : 'Not quite this shadow. Try another!';
      TtsService.instance.speak(hint, langCode: _isUrdu ? 'ur' : 'en');

      _wobbleTimer?.cancel();
      _wobbleTimer = Timer(const Duration(milliseconds: 700), () {
        if (mounted && _wobbleId == source.id) {
          setState(() => _wobbleId = null);
        }
      });
    }
  }

  Future<void> _triggerCompletion() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (_currentRound == _allRounds.length - 1) {
      HapticFeedback.mediumImpact();
      return setState(() => _isCompleted = true);
    }
    setState(() {
      _currentRound++;
      _matchedIds.clear();
      _selectedSourceId = null;
      _wobbleId = null;
    });
    TtsService.instance.speak(_isUrdu ? 'بہت خوب! اب نئے سائے تلاش کریں۔' : 'Well done! Now find the next shadows.', langCode: _isUrdu ? 'ur' : 'en');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.childBackground,
      body: Stack(
        children: [
          // Background Gradient Ambience
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFFF3E8FF),
                    Color(0xFFFAF5FF),
                    Color(0xFFE0E7FF),
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 6),
                _buildScoreBadge(),
                const SizedBox(height: 16),

                // Main Matching Stage: Left = Colorful Items, Right = Mixed Shadow Targets
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // Left Column: Items to Drag
                        _buildItemsColumn(),

                        // Center Connecting Divider
                        Container(
                          width: 2,
                          height: 280,
                          decoration: BoxDecoration(
                            color: const Color(0xFFA855F7).withOpacity(0.2),
                            borderRadius: BorderRadius.circular(1),
                          ),
                        ),

                        // Right Column: Mixed Dark Shadow Targets
                        _buildShadowsColumn(),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),
              ],
            ),
          ),

          // Completion Celebration Overlay
          if (_isCompleted)
            CelebrationOverlay(
              moduleTitle: _isUrdu ? 'سائے ملانے کا مشن' : 'Shadow Match Puzzle',
              onContinue: () => Navigator.of(context).pop(true),
            ),
        ],
      ),
    );
  }

  Widget _buildHeader() => GameHeader(
        title: _isUrdu ? 'سائے ملائیں' : 'Shadow Match',
        icon: Icons.contrast_rounded,
        color: const Color(0xFFA855F7),
        onSpeak: _speakInstruction,
      );

  Widget _buildScoreBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD8B4FE), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Round indicator badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFA855F7).withOpacity(0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              _isUrdu ? 'راؤنڈ ${_currentRound + 1}/3' : 'Round ${_currentRound + 1}/3',
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFFA855F7),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _isUrdu ? 'ملائے گئے سائے: ${_matchedIds.length}/3' : 'Shadows Matched: ${_matchedIds.length}/3',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsColumn() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _items.map((item) {
        final isMatched = _matchedIds.contains(item.id);
        final isSelected = _selectedSourceId == item.id;
        final isWobbling = _wobbleId == item.id;

        if (isMatched) {
          return SizedBox(
            width: 86,
            height: 94,
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.mintGreen.withOpacity(0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppTheme.mintGreen,
                  size: 32,
                ),
              ),
            ),
          );
        }

        final card = _buildColorItemCard(item, isSelected);

        return Draggable<ShadowMatchItem>(
          key: Key('draggable_${item.id}'),
          data: item,
          feedback: Material(
            color: Colors.transparent,
            child: Transform.scale(scale: 1.15, child: card),
          ),
          childWhenDragging: Opacity(opacity: 0.25, child: card),
          child: GestureDetector(
            onTap: () {
              setState(() {
                _selectedSourceId = (_selectedSourceId == item.id) ? null : item.id;
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.elasticOut,
              transform: Matrix4.translationValues(
                isWobbling ? (math.sin(DateTime.now().millisecondsSinceEpoch) * 10) : 0,
                0,
                0,
              ),
              child: card,
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildShadowsColumn() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: _shuffledShadows.map((item) {
        final isMatched = _matchedIds.contains(item.id);

        return DragTarget<ShadowMatchItem>(
          key: Key('shadow_target_${item.id}'),
          onWillAcceptWithDetails: (details) => !isMatched,
          onAcceptWithDetails: (details) => _onMatch(details.data, item),
          builder: (context, candidateData, rejectedData) {
            final isHovered = candidateData.isNotEmpty;

            return GestureDetector(
              onTap: () {
                if (_selectedSourceId != null && !isMatched) {
                  final source = _items.firstWhere((i) => i.id == _selectedSourceId);
                  _onMatch(source, item);
                }
              },
              child: AnimatedScale(
                duration: const Duration(milliseconds: 200),
                scale: isHovered ? 1.08 : 1.0,
                child: _buildShadowSilhouetteCard(item, isMatched),
              ),
            );
          },
        );
      }).toList(),
    );
  }

  Widget _buildColorItemCard(ShadowMatchItem item, bool isSelected) {
    return Container(
      width: 86,
      height: 94,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isSelected ? item.primaryColor : const Color(0xFFE9D5FF),
          width: isSelected ? 3.0 : 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: item.primaryColor.withOpacity(isSelected ? 0.35 : 0.12),
            blurRadius: isSelected ? 12 : 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Center(
              child: _picture(item.id),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _isUrdu ? item.titleUr : item.titleEn,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: item.primaryColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildShadowSilhouetteCard(ShadowMatchItem item, bool isMatched) {
    if (isMatched) {
      // Bursts into full vibrant color upon match
      return Container(
        width: 86,
        height: 94,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: item.primaryColor.withOpacity(0.35),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(color: item.primaryColor, width: 2.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Center(
                child: _picture(item.id),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _isUrdu ? item.titleUr : item.titleEn,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: item.primaryColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    // Dark mysterious silhouette outline
    return Container(
      width: 86,
      height: 94,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE0FB),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFA855F7).withOpacity(0.6), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFA855F7).withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: _picture(item.id, shadow: true),
      ),
    );
  }

  static const _pictures = {'cup': '☕', 'shoe': '👟', 'banana': '🍌', 'car': '🚗', 'star': '⭐', 'butterfly': '🦋', 'airplane': '✈️', 'apple': '🍎', 'teddy': '🧸'};

  /// The shadow is the picture itself in one colour, so the outlines always match.
  Widget _picture(String id, {bool shadow = false}) {
    final picture = Text(_pictures[id]!, textScaler: TextScaler.noScaling, style: const TextStyle(fontSize: 42, height: 1.2));
    return shadow ? ColorFiltered(colorFilter: const ColorFilter.mode(Color(0xFF3B2A5C), BlendMode.srcIn), child: picture) : picture;
  }
}
