import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

class CompactDropdown<T> extends StatelessWidget {
  static const _height = 30.0;

  final T value;
  final double width;
  final List<(T, String)> entries;
  final ValueChanged<T> onChanged;

  const CompactDropdown({
    super.key,
    required this.value,
    required this.entries,
    required this.onChanged,
    this.width = 170,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall;
    final shown = entries.where((e) => e.$1 == value).firstOrNull?.$2 ?? '';
    return PopupMenuButton<T>(
      position: PopupMenuPosition.under,
      constraints: BoxConstraints(minWidth: width, maxWidth: width + 80),
      padding: EdgeInsets.zero,
      tooltip: '',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final (id, label) in entries)
          PopupMenuItem<T>(
            value: id,
            height: _height,
            child: Text(label, style: style, overflow: TextOverflow.ellipsis),
          ),
      ],
      child: Container(
        width: width,
        height: _height,
        padding: const EdgeInsets.only(left: Gap.s, right: Gap.xs),
        decoration: BoxDecoration(
          border: Border.all(color: theme.colorScheme.outline),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(shown, style: style, overflow: TextOverflow.ellipsis),
            ),
            const Icon(Icons.arrow_drop_down_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}

class EverySecond extends StatefulWidget {
  final Widget Function(DateTime now) builder;

  const EverySecond({super.key, required this.builder});

  @override
  State<EverySecond> createState() => _EverySecondState();
}

class _EverySecondState extends State<EverySecond> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(DateTime.now());
}
