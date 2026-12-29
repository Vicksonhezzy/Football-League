import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/standing.dart';
import '../providers.dart';
import 'widgets/club_badge.dart';
import 'widgets/empty_state.dart';
import 'widgets/form_guide.dart';

const _statWidth = 30.0;

class StandingsView extends ConsumerWidget {
  const StandingsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final standings = ref.watch(standingsProvider);
    final myClub = ref
        .watch(leagueProvider)
        .value
        ?.teamOf(ref.watch(uidProvider))
        ?.name;

    return switch (standings) {
      AsyncError(:final error) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: "Couldn't load the table",
        message: '$error',
      ),
      AsyncData(:final value) when value.isEmpty => const EmptyState(
        icon: Icons.groups_rounded,
        title: 'No clubs yet',
        message: 'Be the first to join and pick your badge.',
      ),
      AsyncData(:final value) => ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
        children: [
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                const _HeaderRow(),
                for (final s in value)
                  _StandingRow(standing: s, isMine: s.club == myClub),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _Legend(),
        ],
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    Widget stat(String t) => SizedBox(
      width: _statWidth,
      child: Text(t, style: style, textAlign: TextAlign.center),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Row(
        children: [
          SizedBox(width: 28, child: Text('#', style: style)),
          Expanded(child: Text('Club', style: style)),
          stat('P'),
          stat('W'),
          stat('D'),
          stat('L'),
          stat('GD'),
          SizedBox(
            width: _statWidth + 4,
            child: Text('Pts', style: style, textAlign: TextAlign.center),
          ),
        ],
      ),
    );
  }
}

class _StandingRow extends StatelessWidget {
  const _StandingRow({required this.standing, required this.isMine});

  final Standing standing;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final s = standing;
    final numStyle = theme.textTheme.bodyMedium?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    Widget stat(int v) => SizedBox(
      width: _statWidth,
      child: Text('$v', style: numStyle, textAlign: TextAlign.center),
    );

    return Container(
      color: isMine ? scheme.primaryContainer.withValues(alpha: 0.45) : null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '${s.position}',
              style: numStyle?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          ClubBadge(logo: s.logo, name: s.club, size: 26),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.club,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: isMine ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                if (s.form.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  FormGuide(form: s.form),
                ],
              ],
            ),
          ),
          stat(s.played),
          stat(s.won),
          stat(s.drawn),
          stat(s.lost),
          SizedBox(
            width: _statWidth,
            child: Text(
              s.goalDifference > 0
                  ? '+${s.goalDifference}'
                  : '${s.goalDifference}',
              style: numStyle,
              textAlign: TextAlign.center,
            ),
          ),
          SizedBox(
            width: _statWidth + 4,
            child: Text(
              '${s.points}',
              style: numStyle?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    return Text(
      'P played · W won · D drawn · L lost · GD goal difference. '
      'Live scores count as they happen.',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}
