import 'package:flutter/material.dart';

import '../../constants/app_sizes.dart';
import '../../constants/app_theme.dart';
import '../../constants/strings.dart';

/// One round tab in the floating nav.
class NavTab {
  const NavTab(this.icon, this.label);

  final IconData icon;
  final String label;
}

/// The floating white pill nav: round tabs (black when current) with the
/// lime "Mood" action in the middle.
class FloatingNav extends StatelessWidget {
  const FloatingNav({
    super.key,
    required this.tabs,
    required this.current,
    required this.onTab,
    required this.onMood,
    this.badges = const {},
  });

  /// Four tabs: two before the Mood action, two after.
  final List<NavTab> tabs;
  final int current;
  final ValueChanged<int> onTab;
  final VoidCallback onMood;

  /// Tab index -> count shown as a dot.
  final Map<int, int> badges;

  @override
  Widget build(BuildContext context) {
    Widget tab(int i) => _TabButton(
      tab: tabs[i],
      selected: i == current,
      badge: badges[i] ?? 0,
      onTap: () => onTab(i),
    );
    return Container(
      height: AppSizes.navHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(AppSizes.navHeight / 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x140E0E0E),
            blurRadius: 30,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          tab(0),
          tab(1),
          _MoodButton(onTap: onMood),
          tab(2),
          tab(3),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.badge,
    required this.onTap,
  });

  final NavTab tab;
  final bool selected;
  final int badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: badge > 0 ? '${tab.label}, $badge new' : tab.label,
      excludeSemantics: true,
      child: Tooltip(
        message: tab.label,
        child: GestureDetector(
          onTap: onTap,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? AppTheme.ink : AppTheme.card,
                  border: selected ? null : Border.all(color: AppTheme.line),
                ),
                child: Icon(
                  tab.icon,
                  size: 21,
                  color: selected ? AppTheme.card : AppTheme.ink,
                ),
              ),
              if (badge > 0)
                Positioned(
                  right: 2,
                  top: 2,
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppTheme.lime,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppTheme.ink, width: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MoodButton extends StatelessWidget {
  const _MoodButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.lime,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: const SizedBox(
          height: 48,
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 20, 0),
            child: Row(
              children: [
                Icon(Icons.local_bar_rounded, size: 19, color: AppTheme.ink),
                SizedBox(width: 8),
                Text(
                  Strings.navMood,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
