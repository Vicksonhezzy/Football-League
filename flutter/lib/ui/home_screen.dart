import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/club_logos.dart';
import '../providers.dart';
import 'admin_sheets.dart';
import 'fixtures_view.dart';
import 'join_league_sheet.dart';
import 'standings_view.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final canJoin = ref.watch(canJoinProvider);

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(10),
          child: Image.asset(leagueLogoAsset),
        ),
        title: const Text('SBC League'),
        actions: const [_SeasonPicker(), _Menu()],
      ),
      body: IndexedStack(
        index: _tab,
        children: const [StandingsView(), FixturesView()],
      ),
      floatingActionButton: canJoin
          ? FloatingActionButton.extended(
              onPressed: () => showJoinLeagueSheet(context),
              icon: const Icon(Icons.sports_soccer_rounded),
              label: const Text('Join the league'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.leaderboard_outlined),
            selectedIcon: Icon(Icons.leaderboard_rounded),
            label: 'Table',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded),
            label: 'Fixtures',
          ),
        ],
      ),
    );
  }
}

class _SeasonPicker extends ConsumerWidget {
  const _SeasonPicker();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seasons = ref.watch(leagueProvider).value?.seasons ?? const [];
    final season = ref.watch(seasonProvider);
    if (season == null) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      tooltip: 'Season',
      initialValue: season,
      enabled: seasons.length > 1,
      onSelected: (s) => ref.read(selectedSeasonProvider.notifier).select(s),
      itemBuilder: (_) => [
        for (final s in seasons.reversed)
          PopupMenuItem(value: s, child: Text(s)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(season, style: Theme.of(context).textTheme.labelLarge),
            if (seasons.length > 1) const Icon(Icons.arrow_drop_down_rounded),
          ],
        ),
      ),
    );
  }
}

enum _MenuAction { newSeason, makeFixtures, playerId }

class _Menu extends ConsumerWidget {
  const _Menu();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isAdmin = ref.watch(isAdminProvider);
    return PopupMenuButton<_MenuAction>(
      onSelected: (action) => switch (action) {
        _MenuAction.newSeason => startNewSeason(context, ref),
        _MenuAction.makeFixtures => showGenerateFixturesSheet(context),
        _MenuAction.playerId => _showPlayerId(context, ref),
      },
      itemBuilder: (_) => [
        if (isAdmin) ...const [
          PopupMenuItem(
            value: _MenuAction.makeFixtures,
            child: ListTile(
              leading: Icon(Icons.auto_awesome_rounded),
              title: Text('Make fixtures'),
            ),
          ),
          PopupMenuItem(
            value: _MenuAction.newSeason,
            child: ListTile(
              leading: Icon(Icons.add_circle_outline_rounded),
              title: Text('Start new season'),
            ),
          ),
          PopupMenuDivider(),
        ],
        const PopupMenuItem(
          value: _MenuAction.playerId,
          child: ListTile(
            leading: Icon(Icons.badge_outlined),
            title: Text('Your player ID'),
          ),
        ),
      ],
    );
  }

  Future<void> _showPlayerId(BuildContext context, WidgetRef ref) {
    final uid = ref.read(uidProvider);
    final isAdmin = ref.read(isAdminProvider);
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Your player ID'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SelectableText(
              uid,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
            const SizedBox(height: 12),
            Text(
              isAdmin
                  ? 'You are a league admin.'
                  : 'To become an admin, ask an existing admin to add this ID '
                        'to the league’s admins list.',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: uid));
              Navigator.pop(context);
            },
            child: const Text('Copy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}
