import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';

/// The app's card: soft tinted shadow, thin edge, and a lift on hover when it
/// can be tapped.
class Panel extends StatefulWidget {
  const Panel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18), this.margin = const EdgeInsets.symmetric(vertical: 7), this.color, this.border, this.gradient, this.radius = 20});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding, margin;
  final Color? color, border;
  final Gradient? gradient;
  final double radius;
  @override
  State<Panel> createState() => _PanelState();
}

class _PanelState extends State<Panel> {
  bool _hover = false, _down = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tappable = widget.onTap != null;
    final up = tappable && _hover && !_down;
    final r = BorderRadius.circular(widget.radius);
    return Padding(
      padding: widget.margin,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, up ? -3 : 0, 0),
        decoration: BoxDecoration(
          color: widget.gradient == null ? (widget.color ?? cs.surface) : null,
          gradient: widget.gradient,
          borderRadius: r,
          border: widget.gradient != null ? null : Border.all(color: up ? cs.primary.withValues(alpha: .45) : (widget.border ?? cs.outlineVariant)),
          boxShadow: Brand.shadow(context, raised: up || widget.gradient != null),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            button: tappable ? true : null,
            child: InkWell(
              onTap: widget.onTap,
              onHover: tappable ? (v) => setState(() => _hover = v) : null,
              onHighlightChanged: tappable ? (v) => setState(() => _down = v) : null,
              borderRadius: r,
              child: Padding(padding: widget.padding, child: widget.child),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row as a [Panel]: picture, title, details, and something at the end.
class PanelRow extends StatelessWidget {
  const PanelRow({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.onTap, this.footer});
  final Widget? leading, trailing, footer;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          if (leading != null) ...[leading!, const SizedBox(width: 14)],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: t.titleMedium),
              if ((subtitle ?? '').isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(subtitle!, style: t.bodySmall?.copyWith(fontSize: 13.5))),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!] else if (onTap != null) Icon(Icons.chevron_right_rounded, color: Theme.of(context).colorScheme.outline),
        ]),
        ?footer,
      ]),
    );
  }
}

/// A picture with the person's first letter, always the same colour for the
/// same name.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar(this.name, {super.key, this.size = 46});
  final String name;
  final double size;
  static const _colors = [Brand.teal, Brand.violet, Brand.amberDeep, Brand.leaf, Color(0xFF2A68AE), Color(0xFFAE4169)];
  @override
  Widget build(BuildContext context) {
    final c = _colors[name.codeUnits.fold(0, (a, b) => a + b) % _colors.length];
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(size * .36), gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color.lerp(c, Colors.white, .18)!, c])),
        child: Text(name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase(), textScaler: TextScaler.noScaling, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: size * .42)),
      ),
    );
  }
}

/// An icon on a tinted tile.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color, this.size = 46});
  final IconData icon;
  final Color? color;
  final double size;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = color ?? cs.primary;
    final dark = cs.brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: c.withValues(alpha: dark ? .26 : .13), borderRadius: BorderRadius.circular(size * .32)),
      child: Icon(icon, size: size * .5, color: dark ? Color.lerp(c, Colors.white, .45) : c),
    );
  }
}

enum Tone { good, wait, bad, plain }

Color _toneColor(BuildContext context, Tone tone) => switch (tone) { Tone.good => Brand.leaf, Tone.wait => Brand.amberDeep, Tone.bad => Brand.coral, Tone.plain => Theme.of(context).colorScheme.onSurfaceVariant };

/// A small label for a status. It always carries words, not only colour.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.tone = Tone.plain, this.icon});
  final String text;
  final Tone tone;
  final IconData? icon;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = _toneColor(context, tone);
    final ink = dark ? Color.lerp(c, Colors.white, .5)! : Color.lerp(c, Colors.black, .12)!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: c.withValues(alpha: dark ? .24 : .12), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 14, color: ink), const SizedBox(width: 4)],
        Flexible(child: Text(text, style: TextStyle(color: ink, fontSize: 12.5, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// A coloured message inside a page.
class Notice extends StatelessWidget {
  const Notice(this.text, {super.key, this.title, this.icon = Icons.info_outline_rounded, this.tone = Tone.plain, this.action});
  final String text;
  final String? title;
  final IconData icon;
  final Tone tone;
  final Widget? action;
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = tone == Tone.plain ? cs.primary : _toneColor(context, tone);
    final dark = cs.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.withValues(alpha: dark ? .2 : .09), borderRadius: BorderRadius.circular(18), border: Border.all(color: c.withValues(alpha: .28))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, color: dark ? Color.lerp(c, Colors.white, .5) : c, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (title != null) Text(title!, style: Theme.of(context).textTheme.titleSmall),
              Text(text),
            ]),
          ),
        ]),
        if (action != null) Padding(padding: const EdgeInsets.only(top: 12), child: Align(alignment: AlignmentDirectional.centerStart, child: action)),
      ]),
    );
  }
}

class Section extends StatelessWidget {
  const Section(this.title, {super.key, this.trailing, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 22, bottom: 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 17))),
              if (subtitle != null) Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          ?trailing,
        ]),
      );
}

/// Number tiles that wrap to as many columns as the width allows.
class StatRow extends StatelessWidget {
  const StatRow(this.items, {super.key});
  final List<(IconData, String, String)> items;
  static const _tones = [Brand.teal, Brand.violet, Brand.amberDeep, Brand.leaf];
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final cols = box.maxWidth > 620 ? 4 : 2;
        const gap = 12.0;
        final w = (box.maxWidth - (cols - 1) * gap) / cols;
        final t = Theme.of(context).textTheme;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Wrap(spacing: gap, runSpacing: gap, children: [
            for (final (i, (icon, value, label)) in items.indexed)
              SizedBox(
                width: w,
                child: Panel(
                  margin: EdgeInsets.zero,
                  padding: const EdgeInsets.all(15),
                  child: MergeSemantics(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      IconTile(icon, size: 38, color: _tones[i % _tones.length]),
                      const SizedBox(height: 12),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800))),
                      Text(label, style: t.bodySmall),
                    ]),
                  ),
                ),
              ),
          ]),
        );
      });
}

/// Circle that fills as the day's tasks are done.
class ProgressRing extends StatelessWidget {
  const ProgressRing({super.key, required this.value, required this.child, this.size = 72, this.stroke = 8, this.color, this.track});
  final double value, size, stroke;
  final Widget child;
  final Color? color, track;
  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: value),
              duration: const Duration(milliseconds: 700),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => CircularProgressIndicator(value: v, strokeWidth: stroke, strokeCap: StrokeCap.round, color: color, backgroundColor: track ?? Theme.of(context).colorScheme.surfaceContainerHighest),
            ),
          ),
          Padding(padding: EdgeInsets.all(stroke + 4), child: FittedBox(child: child)),
        ]),
      );
}

/// Gradient banner at the top of a dashboard.
class HeroPanel extends StatelessWidget {
  const HeroPanel({super.key, required this.title, this.eyebrow, this.subtitle, this.trailing, this.footer, this.onTap});
  final String title;
  final String? eyebrow, subtitle;
  final Widget? trailing, footer;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Panel(
      gradient: Brand.hero(Theme.of(context).colorScheme),
      onTap: onTap,
      radius: 26,
      padding: const EdgeInsets.all(22),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (eyebrow != null) Text(eyebrow!, style: t.labelLarge?.copyWith(color: Colors.white.withValues(alpha: .88))),
              Text(title, style: t.headlineSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
              if (subtitle != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(subtitle!, style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: .92)))),
            ]),
          ),
          if (trailing != null) ...[const SizedBox(width: 12), trailing!],
        ]),
        if (footer != null) Padding(padding: const EdgeInsets.only(top: 18), child: footer),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState(this.icon, this.title, {super.key, this.message = '', this.action});
  final IconData icon;
  final String title, message;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              IconTile(icon, size: 84),
              const SizedBox(height: 18),
              Text(title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
              if (message.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(message, textAlign: TextAlign.center, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
              if (action != null) Padding(padding: const EdgeInsets.only(top: 20), child: tidy(action!)),
            ]),
          ),
        ),
      );
}
