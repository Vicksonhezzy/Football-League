import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/fixture.dart';
import '../providers.dart';
import 'widgets/club_badge.dart';
import 'widgets/empty_state.dart';

/// Score entry and/or match-day reminder for a tapped fixture.
Future<void> showFixtureActions(
  BuildContext context, {
  required Fixture fixture,
  required bool canScore,
  required bool canRemind,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => canScore
        ? _ScoreSheet(fixture: fixture, canRemind: canRemind)
        : _ReminderSheet(fixture: fixture),
  );
}

class _ScoreSheet extends ConsumerStatefulWidget {
  const _ScoreSheet({required this.fixture, required this.canRemind});

  final Fixture fixture;
  final bool canRemind;

  @override
  ConsumerState<_ScoreSheet> createState() => _ScoreSheetState();
}

class _ScoreSheetState extends ConsumerState<_ScoreSheet> {
  late int _home = widget.fixture.homeScore;
  late int _away = widget.fixture.awayScore;
  late bool _fullTime = widget.fixture.played;
  bool _saving = false;

  Future<void> _save() async {
    final season = ref.read(seasonProvider);
    if (season == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(repositoryProvider)
          .setScore(
            season: season,
            fixtureId: widget.fixture.id,
            homeScore: _home,
            awayScore: _away,
            fullTime: _fullTime,
          );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.fixture;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Update score',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ScoreStepper(
                  name: f.homeClub,
                  logo: f.homeLogo,
                  value: _home,
                  onChanged: (v) => setState(() => _home = v),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 64),
                child: Text('–', style: theme.textTheme.headlineMedium),
              ),
              Expanded(
                child: _ScoreStepper(
                  name: f.awayClub,
                  logo: f.awayLogo,
                  value: _away,
                  onChanged: (v) => setState(() => _away = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SwitchListTile(
            value: _fullTime,
            onChanged: (v) => setState(() => _fullTime = v),
            title: const Text('Full time'),
            subtitle: const Text('Leave off while the match is still going'),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _saving
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save'),
          ),
          if (widget.canRemind && !f.started) ...[
            const SizedBox(height: 8),
            _RemindButton(fixture: f),
          ],
        ],
      ),
    );
  }
}

class _ScoreStepper extends StatelessWidget {
  const _ScoreStepper({
    required this.name,
    required this.logo,
    required this.value,
    required this.onChanged,
  });

  final String name;
  final String logo;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        ClubBadge(logo: logo, name: name, size: 44),
        const SizedBox(height: 8),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Text(
          '$value',
          style: theme.textTheme.displaySmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.filledTonal(
              tooltip: 'One less',
              onPressed: value > 0 ? () => onChanged(value - 1) : null,
              icon: const Icon(Icons.remove_rounded),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              tooltip: 'Goal',
              onPressed: () => onChanged(value + 1),
              icon: const Icon(Icons.add_rounded),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReminderSheet extends StatelessWidget {
  const _ReminderSheet({required this.fixture});

  final Fixture fixture;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${fixture.homeClub} vs ${fixture.awayClub}',
            style: theme.textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Scores can be entered from match day.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          _RemindButton(fixture: fixture),
        ],
      ),
    );
  }
}

class _RemindButton extends ConsumerStatefulWidget {
  const _RemindButton({required this.fixture});

  final Fixture fixture;

  @override
  ConsumerState<_RemindButton> createState() => _RemindButtonState();
}

class _RemindButtonState extends ConsumerState<_RemindButton> {
  bool _sending = false;

  Future<void> _send() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Send match-day reminder?'),
        content: const Text('Everyone in the league gets a notification.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _sending = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(repositoryProvider)
          .sendMatchDayReminder(widget.fixture, ref.read(uidProvider));
      if (mounted) Navigator.pop(context);
      messenger.showSnackBar(const SnackBar(content: Text('Reminder sent')));
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: _sending ? null : _send,
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
      icon: const Icon(Icons.notifications_active_outlined),
      label: const Text('Send match-day reminder'),
    );
  }
}
