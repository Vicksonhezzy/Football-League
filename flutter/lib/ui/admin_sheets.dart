import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../core/fixture_generator.dart';
import '../core/season.dart';
import '../providers.dart';
import 'widgets/empty_state.dart';

Future<void> startNewSeason(BuildContext context, WidgetRef ref) async {
  final league = ref.read(leagueProvider).value;
  if (league == null) return;
  final next = nextSeasonLabel(league.currentSeason);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      icon: const Icon(Icons.add_circle_outline_rounded),
      title: Text('Start season $next?'),
      content: Text(
        'All ${league.teams.length} clubs carry over with a fresh table. '
        'Past seasons stay viewable from the season menu.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Start season'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  try {
    final season = await ref.read(repositoryProvider).startNewSeason(league);
    ref.read(selectedSeasonProvider.notifier).select(null);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Season $season started')));
    }
  } catch (e) {
    if (context.mounted) showError(context, e);
  }
}

Future<void> showGenerateFixturesSheet(BuildContext context) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const _GenerateFixturesSheet(),
    );

class _GenerateFixturesSheet extends ConsumerStatefulWidget {
  const _GenerateFixturesSheet();

  @override
  ConsumerState<_GenerateFixturesSheet> createState() =>
      _GenerateFixturesSheetState();
}

class _GenerateFixturesSheetState
    extends ConsumerState<_GenerateFixturesSheet> {
  DateTimeRange? _range;
  bool _doubleRound = true;
  bool _skipWeekends = true;
  bool _saving = false;

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
      initialDateRange: _range,
      helpText: 'Season dates',
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _generate() async {
    final league = ref.read(leagueProvider).value;
    final season = league?.currentSeason;
    if (league == null || season == null || _range == null) return;

    setState(() => _saving = true);
    try {
      final clubs = await ref.read(clubsForSeasonProvider(season).future);
      final fixtures = generateFixtures(
        teams: clubs,
        start: _range!.start,
        end: _range!.end,
        doubleRound: _doubleRound,
        skipWeekends: _skipWeekends,
      );
      await ref.read(repositoryProvider).saveFixtures(season, fixtures);
      ref.read(selectedSeasonProvider.notifier).select(null);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e is ArgumentError ? '${e.message}' : e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final season = ref.watch(leagueProvider).value?.currentSeason;
    final clubs = season == null
        ? const <Never>[]
        : ref.watch(clubsForSeasonProvider(season)).value ?? const [];
    final existing = season == null
        ? const <Never>[]
        : ref.watch(fixturesForSeasonProvider(season)).value ?? const [];

    if (existing.isNotEmpty) {
      return EmptyState(
        icon: Icons.event_available_rounded,
        title: 'Season $season already has fixtures',
        message: 'Start a new season to make a new set.',
      );
    }
    if (clubs.length < 2) {
      return const EmptyState(
        icon: Icons.groups_rounded,
        title: 'Not enough clubs yet',
        message: 'At least two clubs need to join first.',
      );
    }

    final rounds = roundRobin(clubs, doubleRound: _doubleRound);
    final matchCount = rounds.fold(0, (n, r) => n + r.length);
    final days = _range == null
        ? 0
        : matchDays(
            _range!.start,
            _range!.end,
            skipWeekends: _skipWeekends,
          ).length;
    final fmt = DateFormat('d MMM yyyy');

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Make fixtures for $season', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            '${clubs.length} clubs',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _pickRange,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            icon: const Icon(Icons.date_range_rounded),
            label: Text(
              _range == null
                  ? 'Choose season dates'
                  : '${fmt.format(_range!.start)} – ${fmt.format(_range!.end)}',
            ),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _doubleRound,
            onChanged: (v) => setState(() => _doubleRound = v),
            title: const Text('Home and away'),
            subtitle: const Text('Every pair plays twice'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _skipWeekends,
            onChanged: (v) => setState(() => _skipWeekends = v),
            title: const Text('Weekdays only'),
          ),
          const SizedBox(height: 8),
          Text(
            _range == null
                ? '$matchCount matches in ${rounds.length} rounds'
                : days == 0
                ? 'No match days in that range'
                : '$matchCount matches in ${rounds.length} rounds over '
                      '$days match days'
                      '${rounds.length > days ? ' (some days host more than one round)' : ''}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _range != null && days > 0 && !_saving
                ? _generate
                : null,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Make fixtures'),
          ),
        ],
      ),
    );
  }
}
