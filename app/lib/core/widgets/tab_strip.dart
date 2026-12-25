import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'narrow.dart';

class TabEntry {
  final String name;
  final IconData? icon;
  final Widget body;

  const TabEntry(this.name, this.body, {this.icon});
}

class TabStrip extends StatefulWidget {
  final List<TabEntry> tabs;

  const TabStrip({super.key, required this.tabs});

  @override
  State<TabStrip> createState() => _TabStripState();
}

class _TabStripState extends State<TabStrip> {
  var _index = 0;
  final _opened = {0};

  List<Widget> _buttons() => [
    for (var i = 0; i < widget.tabs.length; i++)
      _TabButton(
        tab: widget.tabs[i],
        selected: i == _index,
        onTap: () => setState(() {
          _index = i;
          _opened.add(i);
        }),
      ),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        isNarrow(context)
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.all(Gap.s),
                child: Row(children: _buttons()),
              )
            : Padding(
                padding: const EdgeInsets.all(Gap.m),
                child: Wrap(
                  spacing: Gap.xs,
                  runSpacing: Gap.xs,
                  children: _buttons(),
                ),
              ),
        Divider(height: 1, color: scheme.outlineVariant),
        Expanded(
          child: IndexedStack(
            index: _index,
            sizing: StackFit.expand,
            children: [
              for (var i = 0; i < widget.tabs.length; i++)
                _opened.contains(i) ? widget.tabs[i].body : const SizedBox(),
            ],
          ),
        ),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  final TabEntry tab;
  final bool selected;
  final VoidCallback onTap;

  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final icon = tab.icon;
    final color = selected
        ? scheme.onPrimaryContainer
        : scheme.onSurfaceVariant;
    return Material(
      color: selected ? scheme.primaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Gap.m, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 6),
              ],
              Text(
                tab.name,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
