import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/tables/game_tables.dart';
import '../../../../core/widgets/narrow.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/tab_strip.dart';
import '../../domain/entities/account_state.dart';
import '../../domain/entities/social.dart';
import '../../domain/repositories/game_requests.dart';
import '../account_state_texts.dart';
import '../cubit/account_state_cubit.dart';
import 'data_parts.dart';

class GuildTab extends StatelessWidget {
  final AccountStateCubit numbers;
  final GameTables tables;
  final GameRequests requests;

  const GuildTab({
    super.key,
    required this.numbers,
    required this.tables,
    required this.requests,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AccountStateCubit, AccountState>(
      bloc: numbers,
      builder: (context, state) {
        final s = state.social;
        if (s == const SocialState()) {
          return const WaitingForData('Khởi động để xem bang.');
        }
        final inGuild = (s.guildId ?? 0) != 0;
        final helps = s.helps;
        final gifts = s.gifts;
        final narrow = isNarrow(context);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!narrow) ...[
              SizedBox(width: 330, child: _Left(social: s)),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child: TabStrip(
                tabs: [
                  if (narrow) TabEntry('Tổng quan', _Left(social: s)),
                  TabEntry(
                    'Thành viên',
                    DataPage(
                      wideCards: [
                        if (inGuild)
                          _Action(
                            icon: Icons.refresh_rounded,
                            label: 'Tải danh sách thành viên',
                            onTap: () => _send(
                              context,
                              requests.guildMembers,
                              'Đã xin danh sách thành viên.',
                            ),
                          ),
                        DataCard(
                          title: 'Thành viên bang',
                          child: GridTable(
                            columns: const [
                              GridColumn('Tên', flex: 3),
                              GridColumn('Chức', flex: 2),
                              GridColumn('Lực chiến', flex: 2, numeric: true),
                              GridColumn('Đã giết', flex: 2, numeric: true),
                            ],
                            rows: [
                              for (final m
                                  in s.members ?? const <GuildMember>[])
                                GridRow([
                                  m.name,
                                  AccountStateTexts.guildRank(m.rank),
                                  thousands(m.power),
                                  thousands(m.kills),
                                ]),
                            ],
                            empty: 'Server chưa gửi danh sách thành viên.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabEntry(
                    'Xin giúp đỡ',
                    DataPage(
                      wideCards: [
                        if (inGuild)
                          _Action(
                            icon: Icons.volunteer_activism_rounded,
                            label: 'Giúp tất cả (${helps?.length ?? 0})',
                            onTap: (helps ?? const []).isEmpty
                                ? null
                                : () => _send(
                                    context,
                                    () => requests.helpOthers([
                                      for (final h in helps!) h.serial,
                                    ]),
                                    'Đã gửi giúp đỡ.',
                                  ),
                          ),
                        DataCard(
                          title: 'Xin giúp đỡ',
                          child: GridTable(
                            columns: const [
                              GridColumn('Người xin', flex: 3),
                              GridColumn('Việc', flex: 2),
                              GridColumn('Cấp', width: 60, numeric: true),
                              GridColumn('Đã giúp', width: 90, numeric: true),
                            ],
                            rows: [
                              for (final h in helps ?? const <HelpRequest>[])
                                GridRow([
                                  h.player,
                                  AccountStateTexts.helpKind(h.kind),
                                  '${h.level}',
                                  '${h.helped} / ${h.helpMax}',
                                ]),
                            ],
                            empty: helps == null
                                ? 'Server chưa gửi danh sách xin giúp.'
                                : 'Không ai đang xin giúp.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabEntry(
                    'Quà bang',
                    DataPage(
                      wideCards: [
                        if (inGuild) _giftButtons(context, state, gifts),
                        DataCard(
                          title: 'Quà bang (bấm dòng chưa mở để mở)',
                          child: GridTable(
                            columns: const [
                              GridColumn('Hộp', flex: 3),
                              GridColumn('Người tặng', flex: 2),
                              GridColumn('Nhận lúc', flex: 2),
                              GridColumn('Trong hộp', flex: 3),
                            ],
                            rows: [
                              for (final g in gifts ?? const <GuildGift>[])
                                GridRow(
                                  [
                                    AccountStateTexts.giftBox(tables, g.boxId),
                                    g.sender.isEmpty ? 'Ẩn danh' : g.sender,
                                    shortDateTime(g.receivedAt),
                                    g.isUnopened
                                        ? 'Chưa mở'
                                        : '${AccountStateTexts.item(tables, g.itemId)} x${g.count}',
                                  ],
                                  onTap: g.isUnopened
                                      ? () => _send(
                                          context,
                                          () => requests.openGift(g.serial),
                                          'Đã gửi mở hộp.',
                                        )
                                      : null,
                                ),
                            ],
                            empty: gifts == null
                                ? 'Chưa tải danh sách quà bang.'
                                : 'Không có quà bang.',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _giftButtons(
    BuildContext context,
    AccountState state,
    List<GuildGift>? gifts,
  ) {
    bool bought(GuildGift g) => tables.buyGiftBoxes.contains(g.boxId);
    final unopened = [...?gifts?.where((g) => g.isUnopened)];
    final done = [...?gifts?.where((g) => !g.isUnopened)];
    return Wrap(
      spacing: Gap.s,
      runSpacing: Gap.s,
      children: [
        _Action(
          icon: Icons.card_giftcard_rounded,
          label: 'Tải quà bang',
          onTap: () =>
              _send(context, requests.loadGifts, 'Đã xin danh sách quà bang.'),
        ),
        if ((state.vipLevel ?? 0) >= GuildGift.openAllFromVip)
          _Action(
            icon: Icons.redeem_rounded,
            label: 'Mở tất cả quà',
            onTap: unopened.isEmpty
                ? null
                : () => _send(
                    context,
                    () => [
                      if (!unopened.every(bought)) requests.openAllGifts(),
                      for (final g in unopened.where(bought))
                        requests.openGift(g.serial),
                    ].every((sent) => sent),
                    'Đã gửi mở tất cả quà.',
                  ),
          ),
        _Action(
          icon: Icons.delete_outline_rounded,
          label: 'Xoá hộp đã mở',
          onTap: done.isEmpty
              ? null
              : () => _send(
                  context,
                  () => [
                    if (!done.every(bought)) requests.deleteOpenedGifts(),
                    for (final g in done.where(bought))
                      requests.deleteBoughtGift(g.serial),
                  ].every((sent) => sent),
                  'Đã gửi xoá các hộp đã mở.',
                ),
        ),
      ],
    );
  }

  void _send(BuildContext context, bool Function() request, String done) {
    final ok = request();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? done : 'Phiên chưa vào game: bấm Khởi động trước.'),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _Action({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FilledButton.tonalIcon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
    ),
  );
}

class _Left extends StatelessWidget {
  final SocialState social;

  const _Left({required this.social});

  @override
  Widget build(BuildContext context) {
    final guild = social.guild;
    final gifts = social.gifts;
    return ListView(
      padding: const EdgeInsets.all(Gap.m),
      children: [
        DataCard(
          title: 'Thông tin bang',
          child: GridTable(
            columns: const [
              GridColumn('Mục', flex: 2),
              GridColumn('Giá trị', flex: 3, numeric: true),
            ],
            rows: [
              GridRow(['Bang', _name(social)]),
              if (guild != null) ...[
                GridRow(['Trưởng bang', guild.leader]),
                GridRow(['Thành viên', '${guild.memberCount}']),
                GridRow(['Lực chiến', thousands(guild.power)]),
              ],
              GridRow(['Xu bang', thousands(social.guildCoins)]),
            ],
          ),
        ),
        const SizedBox(height: Gap.m),
        DataCard(
          title: 'Thống kê quà',
          child: GridTable(
            columns: const [
              GridColumn('Mục', flex: 2),
              GridColumn('Giá trị', flex: 2, numeric: true),
            ],
            rows: [
              GridRow(['Xin giúp', '${social.helps?.length ?? notRead}']),
              GridRow(['Quà', '${gifts?.length ?? notRead}']),
              GridRow([
                'Chưa mở',
                '${gifts?.where((g) => g.isUnopened).length ?? notRead}',
              ]),
            ],
          ),
        ),
      ],
    );
  }

  static String _name(SocialState s) {
    final guild = s.guild;
    return switch (s.guildId) {
      null => notRead,
      0 => 'Chưa vào bang',
      final id when guild == null => 'Mã $id',
      _ => guild.tag.isEmpty ? guild.name : '[${guild.tag}] ${guild.name}',
    };
  }
}
