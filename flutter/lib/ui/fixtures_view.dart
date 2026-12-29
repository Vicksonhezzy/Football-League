import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/theme.dart';
import '../models/fixture.dart';
import '../providers.dart';
import 'score_sheet.dart';
import 'widgets/club_badge.dart';
import 'widgets/empty_state.dart';

class FixturesView extends ConsumerStatefulWidget {
  const FixturesView({super.key});

  @override
  ConsumerState<FixturesView> createState() => _FixturesViewState();
}

class _FixturesViewState extends ConsumerState<FixturesView> {
  final _nextKey = GlobalKey();
  String? _scrolledForSeason;

  /// Once per season, bring the next unfinished match day into view.
  void _scrollToNext(String? season) {
    if (season == null || _scrolledForSeason == season) return;
    _scrolledForSeason = season;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _nextKey.currentContext;
      if (ctx != null && ctx.mounted) {
        Scrollable.ensureVisible(ctx, alignment: 0.05);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final fixtures = ref.watch(fixturesProvider);
    final season = ref.watch(seasonProvider);

    return switch (fixtures) {
      AsyncError(:final error) => EmptyState(
        icon: Icons.error_outline_rounded,
        title: "Couldn't load fixtures",
        message: '$error',
      ),
      AsyncData(:final value) when value.isEmpty => EmptyState(
        icon: Icons.event_busy_rounded,
        title: 'No fixtures yet',
        message: ref.watch(isAdminProvider)
            ? 'Use the menu to make fixtures once everyone has joined.'
            : 'An admin will make the fixtures once everyone has joined.',
      ),
      AsyncData(:final value) => _buildList(value, season),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _buildList(List<Fixture> fixtures, String? season) {
    final days = groupBy(
      fixtures,
      (Fixture f) =>
          DateTime(f.dateTime.year, f.dateTime.month, f.dateTime.day),
    );
    final nextDay = days.entries
        .firstWhereOrNull((e) => e.value.any((f) => !f.played))
        ?.key;
    _scrollToNext(season);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final MapEntry(key: day, value: matches) in days.entries) ...[
            _DayHeader(
              key: day == nextDay ? _nextKey : null,
              day: day,
              round: matches.first.round,
            ),
            for (final f in matches)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: FixtureCard(fixture: f),
              ),
          ],
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({super.key, required this.day, this.round});

  final DateTime day;
  final int? round;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final label = day == today
        ? 'Today'
        : day == today.add(const Duration(days: 1))
        ? 'Tomorrow'
        : DateFormat('EEEE d MMMM').format(day);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Row(
        children: [
          Text(
            label,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          if (round != null)
            Text(
              'Round $round',
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

class FixtureCard extends ConsumerWidget {
  const FixtureCard({super.key, required this.fixture});

  final Fixture fixture;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = fixture;
    final uid = ref.watch(uidProvider);
    final isAdmin = ref.watch(isAdminProvider);
    final current = ref.watch(viewingCurrentSeasonProvider);
    final mine = f.involves(uid);

    final canScore =
        current && f.isDue(DateTime.now()) && (isAdmin || (mine && !f.played));
    final canRemind = current && isAdmin && !f.played;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: mine
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: Theme.of(context).colorScheme.primary,
                width: 1.5,
              ),
            )
          : null,
      child: InkWell(
        onTap: canScore || canRemind
            ? () => showFixtureActions(
                context,
                fixture: f,
                canScore: canScore,
                canRemind: canRemind,
              )
            : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _TeamLine(
                      name: f.homeClub,
                      logo: f.homeLogo,
                      score: f.counts ? f.homeScore : null,
                      winner: f.played && f.homeScore > f.awayScore,
                    ),
                    const SizedBox(height: 10),
                    _TeamLine(
                      name: f.awayClub,
                      logo: f.awayLogo,
                      score: f.counts ? f.awayScore : null,
                      winner: f.played && f.awayScore > f.homeScore,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(width: 52, child: _Status(fixture: f)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamLine extends StatelessWidget {
  const _TeamLine({
    required this.name,
    required this.logo,
    required this.score,
    required this.winner,
  });

  final String name;
  final String logo;
  final int? score;
  final bool winner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final weight = winner ? FontWeight.w800 : FontWeight.w500;
    return Row(
      children: [
        ClubBadge(logo: logo, name: name, size: 24),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyLarge?.copyWith(fontWeight: weight),
          ),
        ),
        if (score != null)
          Text(
            '$score',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: weight,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.fixture});

  final Fixture fixture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (fixture.isLive) {
      return _Pill(text: 'LIVE', color: scheme.loss, onColor: scheme.onError);
    }
    if (fixture.played) {
      return _Pill(
        text: 'FT',
        color: scheme.surfaceContainerHighest,
        onColor: scheme.onSurfaceVariant,
      );
    }
    return Text(
      DateFormat('d MMM').format(fixture.dateTime),
      textAlign: TextAlign.center,
      style: theme.textTheme.labelMedium?.copyWith(
        color: scheme.onSurfaceVariant,
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text, required this.color, required this.onColor});

  final String text;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
            color: onColor,
          ),
        ),
      ),
    );
  }
}
