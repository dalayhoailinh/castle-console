import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/tables/game_tables.dart';
import '../../domain/energy_cap.dart';
import '../../domain/entities/account_state.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class AccountStatePanel extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;

  const AccountStatePanel({
    super.key,
    required this.numbers,
    required this.tables,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        if (state.isEmpty) {
          return const _Hint('Khởi động để xem tài nguyên, VIP và buff.');
        }
        final vipLevel = state.vipLevel;
        final vipPoints = state.vipPoints;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Section(
              title: 'Tài nguyên',
              children: [
                for (final MapEntry(key: kind, value: resource)
                    in state.resources.entries)
                  _ResourceRow(kind: kind, resource: resource),
              ],
            ),
            _Section(
              title: 'Lãnh chúa',
              children: [
                _NumberRow(
                  icon: Icons.workspace_premium_rounded,
                  label: vipLevel == null ? 'VIP' : 'VIP $vipLevel',
                  value: vipPoints == null
                      ? notRead
                      : '${thousands(vipPoints)} điểm',
                ),
                _NumberRow(
                  icon: Icons.directions_run_rounded,
                  label: 'STA',
                  value: thousands(state.stamina),
                ),
                _EnergyRow(
                  energy: state.energy,
                  cap: EnergyCap.of(state, tables),
                ),
                _NumberRow(
                  icon: Icons.toll_rounded,
                  label: 'Xu bang',
                  value: thousands(state.social.guildCoins),
                ),
              ],
            ),
            _Section(
              title: 'Buff',
              children: [
                if (state.buffsKnown &&
                    !state.buffs.any((b) => b.kind == BuffKind.shield))
                  const _NumberRow(
                    icon: Icons.gpp_bad_rounded,
                    label: 'Không khiên',
                    value: '',
                    alarm: true,
                  ),
                for (final buff in state.buffs) _BuffRow(buff: buff),
                if (state.buffs.isEmpty && !state.buffsKnown)
                  const _Hint('Chưa nhận gói buff.'),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: Gap.xs),
          ...children,
        ],
      ),
    );
  }
}

class _ResourceRow extends StatefulWidget {
  static const _icons = {
    ResourceKind.food: Icons.grass_rounded,
    ResourceKind.stone: Icons.landscape_rounded,
    ResourceKind.wood: Icons.forest_rounded,
    ResourceKind.ore: Icons.hardware_rounded,
    ResourceKind.gold: Icons.paid_rounded,
    ResourceKind.anima: Icons.auto_awesome_rounded,
  };

  final ResourceKind kind;
  final Resource resource;

  const _ResourceRow({required this.kind, required this.resource});

  @override
  State<_ResourceRow> createState() => _ResourceRowState();
}

class _ResourceRowState extends State<_ResourceRow> {
  DateTime _since = DateTime.now();

  @override
  void didUpdateWidget(_ResourceRow old) {
    super.didUpdateWidget(old);
    if (old.resource != widget.resource) _since = DateTime.now();
  }

  @override
  Widget build(BuildContext context) {
    final colors = StatusColors.of(context);
    final resource = widget.resource;
    final perHour = resource.perHour;
    return EverySecond(
      builder: (now) {
        final elapsedMs = now.difference(_since).inMilliseconds;
        final stock = resource.stock + perHour * elapsedMs ~/ 3600000;
        return _NumberRow(
          icon: _ResourceRow._icons[widget.kind] ?? Icons.inventory_2_outlined,
          label: AccountStateTexts.resource(widget.kind),
          value: thousands(stock < 0 ? 0 : stock),
          detail: '${signedThousands(perHour)}/giờ',
          detailColor: perHour < 0 ? colors.failed : colors.online,
        );
      },
    );
  }
}

class _BuffRow extends StatelessWidget {
  final Buff buff;

  const _BuffRow({required this.buff});

  @override
  Widget build(BuildContext context) {
    return EverySecond(
      builder: (now) => _NumberRow(
        icon: switch (buff.kind) {
          BuffKind.shield => Icons.shield_rounded,
          BuffKind.antiScout => Icons.visibility_off_rounded,
          BuffKind.other => Icons.auto_fix_high_rounded,
        },
        label: AccountStateTexts.buff(buff),
        value: countdown(buff.endsAt.difference(now)),
      ),
    );
  }
}

class _NumberRow extends StatelessWidget {
  static const _iconSize = 20.0;
  static const _detailWidth = 84.0;

  final IconData icon;
  final String label;
  final String value;
  final String? detail;
  final Color? detailColor;
  final bool alarm;

  const _NumberRow({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.detailColor,
    this.alarm = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final detail = this.detail;
    final red = alarm ? scheme.error : null;
    const figures = [FontFeature.tabularFigures()];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Gap.xs),
      child: Row(
        children: [
          Icon(icon, size: _iconSize, color: red ?? scheme.primary),
          const SizedBox(width: Gap.m),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: red,
                fontWeight: alarm ? FontWeight.w700 : null,
              ),
            ),
          ),
          const SizedBox(width: Gap.s),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: figures,
            ),
          ),
          if (detail != null)
            SizedBox(
              width: _detailWidth,
              child: Text(
                detail,
                textAlign: TextAlign.end,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: detailColor ?? scheme.onSurfaceVariant,
                  fontFeatures: figures,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EnergyRow extends StatelessWidget {
  final Energy? energy;
  final ({int value, bool exact})? cap;

  const _EnergyRow({required this.energy, required this.cap});

  @override
  Widget build(BuildContext context) {
    final energy = this.energy;
    if (energy == null) {
      return const _NumberRow(
        icon: Icons.bolt_rounded,
        label: 'Năng lượng săn',
        value: notRead,
      );
    }
    return EverySecond(
      builder: (now) {
        final cap = this.cap;
        final value = cap == null
            ? energy.at(now)
            : min(energy.at(now), cap.value);
        return _NumberRow(
          icon: Icons.bolt_rounded,
          label: 'Năng lượng săn',
          value: cap == null
              ? thousands(value)
              : '${thousands(value)} / ${cap.exact ? '' : '≥'}${thousands(cap.value)}',
          detail: switch (cap) {
            null => null,
            (exact: false, value: _) => 'chưa đọc đủ',
            (exact: true, value: final top) =>
              '${(value * 100 / top).toStringAsFixed(2)}%',
          },
        );
      },
    );
  }
}

class _Hint extends StatelessWidget {
  final String text;

  const _Hint(this.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: Gap.l),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
