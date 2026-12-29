import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/club_logos.dart';
import '../providers.dart';
import 'widgets/club_badge.dart';
import 'widgets/empty_state.dart';

Future<void> showJoinLeagueSheet(BuildContext context) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => const _JoinLeagueSheet(),
);

class _JoinLeagueSheet extends ConsumerStatefulWidget {
  const _JoinLeagueSheet();

  @override
  ConsumerState<_JoinLeagueSheet> createState() => _JoinLeagueSheetState();
}

class _JoinLeagueSheetState extends ConsumerState<_JoinLeagueSheet> {
  final _name = TextEditingController();
  String? _logo;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref
          .read(repositoryProvider)
          .joinLeague(
            uid: ref.read(uidProvider),
            clubName: _name.text,
            logo: _logo!,
          );
      if (mounted) Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(content: Text('Welcome to the league, ${_name.text.trim()}!')),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final league = ref.watch(leagueProvider).value;
    final name = _name.text.trim();
    final nameTaken = name.isNotEmpty && (league?.isNameTaken(name) ?? false);
    final ready = name.isNotEmpty && !nameTaken && _logo != null && !_saving;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Join the league', style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                TextField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  maxLength: 24,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Club name',
                    errorText: nameTaken ? 'That name is taken' : null,
                  ),
                ),
                Text('Pick a badge', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
              ],
            ),
          ),
          Flexible(
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final slug in clubLogoSlugs)
                  _BadgeTile(
                    slug: slug,
                    taken: league?.isLogoTaken(slug) ?? false,
                    selected: _logo == slug,
                    onTap: () => setState(() => _logo = slug),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: FilledButton(
              onPressed: ready ? _join : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: _saving
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Join'),
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({
    required this.slug,
    required this.taken,
    required this.selected,
    required this.onTap,
  });

  final String slug;
  final bool taken;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: taken ? 'Taken' : slug.replaceAll('_', ' '),
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: selected
              ? BorderSide(color: scheme.primary, width: 2)
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          onTap: taken ? null : onTap,
          child: Opacity(
            opacity: taken ? 0.25 : 1,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: ClubBadge(logo: slug, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}
