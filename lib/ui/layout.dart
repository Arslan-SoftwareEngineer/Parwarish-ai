import 'package:flutter/material.dart';
import '../services/network_status.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';
import 'live.dart';
import 'notifications.dart';
import 'scope.dart';
import 'surfaces.dart';

/// Scrollable page body that stays clear of system bars, the keyboard and
/// notches, and does not stretch across wide screens.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.maxWidth = 760, this.fab = false});
  final List<Widget> children;
  final double maxWidth;

  /// Leaves room under the last item for a floating button.
  final bool fab;

  /// The width dashboards share, so their left edge stays put between pages.
  static const wide = 1040.0;

  static double margin(double available, double maxWidth) => 18 + (available > maxWidth ? (available - maxWidth) / 2 : 0.0);

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: LayoutBuilder(builder: (context, box) {
          final side = margin(box.maxWidth, maxWidth);
          return ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(side, 10, side, fab ? 104 : 36),
            children: [for (final c in children) tidy(c)],
          );
        }),
      );
}

/// Side by side on wide screens, stacked on phones.
class TwoColumns extends StatelessWidget {
  const TwoColumns({super.key, required this.left, required this.right});
  final List<Widget> left, right;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        Widget col(List<Widget> c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: c);
        if (box.maxWidth < 760) return col([...left, ...right]);
        return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: col(left)), const SizedBox(width: 24), Expanded(child: col(right))]);
      });
}

/// A thin strip while the device has no internet.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: NetworkStatus.instance,
        builder: (context, online, _) => Column(children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: online
                ? const SizedBox(width: double.infinity)
                : Material(
                    color: const Color(0xFF8A4F0B),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.cloud_off_rounded, color: Colors.white, size: 18),
                          const SizedBox(width: 8),
                          Flexible(child: Text(tr('No internet. Keep the app open and your changes will be sent when you are back.', 'انٹرنیٹ نہیں ہے۔ ایپ کھلی رکھیں، تبدیلیاں بعد میں بھیج دی جائیں گی۔'), style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500))),
                        ]),
                      ),
                    ),
                  ),
          ),
          // The strip already clears the status bar.
          Expanded(child: MediaQuery.removePadding(context: context, removeTop: !online, child: child)),
        ]),
      );
}

class NavItem {
  const NavItem(this.icon, this.activeIcon, this.label, this.page, {this.badge = 0});
  final IconData icon, activeIcon;
  final String label;
  final Widget Function() page;
  final int badge;
}

/// The frame around every dashboard: a branded side menu on wide screens, a
/// bottom bar on phones with extra pages under "More".
class Shell extends StatelessWidget {
  const Shell({super.key, required this.items, required this.index, required this.onChanged, required this.name, required this.role, required this.onAccount, this.contentWidth = PageBody.wide});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final String name, role;
  final VoidCallback onAccount;
  final double contentWidth;

  static const _slots = 4;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final wide = box.maxWidth >= 900;
        final item = items[index];
        final cs = Theme.of(context).colorScheme;
        final overflow = items.length > _slots + 1;
        final shown = overflow ? items.take(_slots).toList() : items;
        final page = fadeTo(item.page(), item.label);
        final title = Semantics(header: true, child: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: wide ? 28 : 23, fontWeight: FontWeight.w800)));
        final actions = [
          const Bell(),
          IconButton(tooltip: tr('Account', 'اکاؤنٹ'), onPressed: onAccount, icon: PersonAvatar(name, size: 34)),
        ];
        if (wide) {
          return Scaffold(
            body: SafeArea(
              bottom: false,
              child: Row(children: [
                _SideMenu(items: items, index: index, onChanged: onChanged, name: name, role: role),
                Expanded(
                  child: Column(children: [
                    LayoutBuilder(
                      builder: (context, box) => Padding(
                        padding: EdgeInsetsDirectional.only(top: 18, bottom: 8, start: PageBody.margin(box.maxWidth, contentWidth), end: PageBody.margin(box.maxWidth, contentWidth) - 8),
                        child: Row(children: [Expanded(child: title), ...actions]),
                      ),
                    ),
                    Expanded(child: page),
                  ]),
                ),
              ]),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(toolbarHeight: 66, titleSpacing: 20, title: title, actions: [...actions, const SizedBox(width: 10)]),
          body: page,
          bottomNavigationBar: DecoratedBox(
                  decoration: BoxDecoration(color: cs.surface, border: Border(top: BorderSide(color: cs.outlineVariant)), boxShadow: Brand.shadow(context)),
                  child: NavigationBar(
                    selectedIndex: index < shown.length ? index : _slots,
                    onDestinationSelected: (i) => overflow && i == _slots ? _more(context) : onChanged(i),
                    destinations: [
                      for (final n in shown) NavigationDestination(icon: _icon(n, false), selectedIcon: _icon(n, true), label: n.label, tooltip: ''),
                      if (overflow) NavigationDestination(icon: const Icon(Icons.more_horiz_rounded), label: tr('More', 'مزید'), tooltip: ''),
                    ],
                  ),
                ),
        );
      });

  static Widget _icon(NavItem n, bool active) => Badge(isLabelVisible: n.badge > 0, label: Text('${n.badge}'), textColor: Colors.white, backgroundColor: Brand.coral, child: Icon(active ? n.activeIcon : n.icon));

  void _more(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              for (var i = _slots; i < items.length; i++)
                ListTile(
                  leading: IconTile(items[i].icon, size: 42),
                  title: Text(items[i].label),
                  selected: i == index,
                  onTap: () {
                    Navigator.pop(c);
                    onChanged(i);
                  },
                ),
            ]),
          ),
        ),
      );
}

class _SideMenu extends StatelessWidget {
  const _SideMenu({required this.items, required this.index, required this.onChanged, required this.name, required this.role});
  final List<NavItem> items;
  final int index;
  final ValueChanged<int> onChanged;
  final String name, role;

  Widget _row(BuildContext context, int i, NavItem n) {
    final cs = Theme.of(context).colorScheme;
    final on = i == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Material(
        color: on ? cs.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: Semantics(
          selected: on,
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => onChanged(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(children: [
                Icon(on ? n.activeIcon : n.icon, size: 22, color: on ? cs.onPrimary : cs.onSurfaceVariant),
                const SizedBox(width: 13),
                Expanded(child: Text(n.label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: on ? cs.onPrimary : cs.onSurface, fontWeight: on ? FontWeight.w700 : FontWeight.w500))),
                if (n.badge > 0) Badge(label: Text('${n.badge}'), textColor: Colors.white, backgroundColor: Brand.coral),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Container(
      width: 252,
      margin: const EdgeInsetsDirectional.fromSTEB(18, 18, 0, 18),
      decoration: BoxDecoration(color: cs.surface, borderRadius: BorderRadius.circular(24), border: Border.all(color: cs.outlineVariant), boxShadow: Brand.shadow(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 14),
          child: Row(children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.asset('assets/images/app_logo.png', width: 42, height: 42, cacheWidth: 126, errorBuilder: (_, _, _) => const IconTile(Icons.spa_rounded, size: 42))),
            const SizedBox(width: 12),
            Expanded(child: Text('Parwarish.ai', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
          ]),
        ),
        Expanded(child: ListView(padding: const EdgeInsets.symmetric(horizontal: 12), children: [for (final (i, n) in items.indexed) _row(context, i, n)])),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            PersonAvatar(name, size: 38),
            const SizedBox(width: 11),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: t.labelLarge), Text(role, style: t.bodySmall)])),
          ]),
        ),
      ]),
    );
  }
}
