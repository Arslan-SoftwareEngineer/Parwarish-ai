import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/localization_service.dart';
import '../ui/kit.dart';

/// First-launch story: a journey from a seed to a garden.
class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  bool get _still => MediaQuery.disableAnimationsOf(context);

  final _pages = PageController();
  int _page = 0;
  final Set<int> _tapped = {};

  static const _story = [
    ('🌱', '🌸', 'Welcome to Parwarish', 'خوش آمدید', 'This app is for parents. It helps you care for your child and see them grow in everyday life skills.', 'یہ ایپ والدین کے لیے ہے۔ روزمرہ کاموں میں اپنے بچے کی پرورش اور ترقی دیکھیں۔', Color(0xFF0F7C7C)),
    ('🤝', '🏥', 'You are not alone', 'آپ اکیلے نہیں', 'Choose a verified therapy centre and send a request. Your therapist builds a plan for your child.', 'تصدیق شدہ مرکز منتخب کریں اور درخواست بھیجیں۔ معالج آپ کے بچے کا منصوبہ بنائے گا۔', Color(0xFF2F855A)),
    ('🧸', '🎮', 'Learning feels like play', 'کھیل کھیل میں سیکھیں', 'Open the Child Space for calm lessons and games: washing hands, dressing, speaking and more.', 'بچے کی دنیا کھولیں: ہاتھ دھونا، کپڑے پہننا، بولنا اور بہت کچھ۔', Color(0xFFB86A12)),
    ('📒', '⭐', 'See every small step', 'ہر قدم دیکھیں', 'Check what was assigned, what is done, and what your therapist says about today.', 'دیکھیں کیا کام ملا، کیا مکمل ہوا، اور معالج نے آج کیا کہا۔', Color(0xFF6558C4)),
    ('🌳', '🌈', 'Our journey starts now', 'سفر شروع کریں', 'Small steps every day add up. Let us walk this path together.', 'روز کے چھوٹے قدم بڑی تبدیلی لاتے ہیں۔ آئیں ساتھ چلیں۔', Color(0xFF0A5659)),
  ];

  void _go(int i) => _pages.animateToPage(i, duration: const Duration(milliseconds: 450), curve: Curves.easeInOutCubic);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _story[_page].$7;
    final last = _page == _story.length - 1;
    return Scaffold(
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 450),
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: .28), Theme.of(context).scaffoldBackgroundColor])),
        child: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(children: [
                TextButton.icon(onPressed: LocalizationService.instance.toggleLanguage, icon: const Icon(Icons.translate_rounded, size: 18), label: Text(tr('اردو', 'English'))),
                const Spacer(),
                if (!last) TextButton(onPressed: widget.onDone, child: Text(tr('Skip', 'چھوڑیں'))),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pages,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _story.length,
                itemBuilder: (context, i) {
                  final s = _story[i];
                  final opened = _tapped.contains(i);
                  return LayoutBuilder(builder: (context, box) {
                    final art = (box.maxHeight * .42).clamp(120.0, 260.0);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minHeight: box.maxHeight),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Semantics(
                            button: true,
                            label: tr('Tap the picture', 'تصویر کو چھوئیں'),
                            child: GestureDetector(
                              onTap: () => setState(() => opened ? _tapped.remove(i) : _tapped.add(i)),
                              child: Container(
                                width: art,
                                height: art,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.surface, border: Border.all(color: s.$7.withValues(alpha: .25), width: 10), boxShadow: [BoxShadow(color: s.$7.withValues(alpha: .28), blurRadius: 40, offset: const Offset(0, 18))]),
                                child: Text(opened ? s.$2 : s.$1, key: ValueKey(opened), style: TextStyle(fontSize: art * .44)).animate(key: ValueKey('$i$opened')).scale(begin: const Offset(.4, .4), duration: 500.ms, curve: Curves.elasticOut),
                              ),
                            ).animate(onPlay: (c) => _still ? c.stop() : c.repeat(reverse: true)).moveY(begin: -5, end: 5, duration: 1800.ms, curve: Curves.easeInOut),
                          ),
                          const SizedBox(height: 8),
                          Text(tr('Tap the picture ✨', 'تصویر کو چھوئیں ✨'), style: Theme.of(context).textTheme.bodySmall),
                          const SizedBox(height: 24),
                          Text(tr(s.$3, s.$4), textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)).animate().fadeIn(duration: 400.ms).slideY(begin: .3),
                          const SizedBox(height: 14),
                          Text(tr(s.$5, s.$6), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.5)).animate().fadeIn(delay: 200.ms, duration: 500.ms),
                        ]),
                      ),
                    );
                  });
                },
              ),
            ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (var i = 0; i < _story.length; i++)
                AnimatedContainer(duration: const Duration(milliseconds: 250), margin: const EdgeInsets.all(4), width: i == _page ? 26 : 9, height: 9, decoration: BoxDecoration(color: i <= _page ? color : color.withValues(alpha: .25), borderRadius: BorderRadius.circular(9))),
            ]),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 16),
              child: column(FilledButton(
                style: FilledButton.styleFrom(backgroundColor: color, foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 54)),
                onPressed: () => last ? widget.onDone() : _go(_page + 1),
                child: Text(last ? tr('Get started', 'شروع کریں') : tr('Next', 'اگلا')),
              )),
            ),
          ]),
        ),
      ),
    );
  }
}
