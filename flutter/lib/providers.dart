import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/standings.dart';
import 'data/league_repository.dart';
import 'data/push_notifications.dart';
import 'models/fixture.dart';
import 'models/league.dart';
import 'models/standing.dart';
import 'models/team.dart';

final repositoryProvider = Provider(
  (ref) => LeagueRepository(FirebaseFirestore.instance),
);

/// Signs in (anonymously, so each install gets a stable uid that works on
/// both Android and iOS) and sets up push. Fails visibly instead of
/// retrying forever.
final startupProvider = FutureProvider<User>(
  (ref) async {
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user!;
    unawaited(
      PushNotifications.instance.init().catchError(
        (Object e) => debugPrint('Push setup failed: $e'),
      ),
    );
    return user;
  },
  // Riverpod retries failed providers by default, which would keep the
  // splash spinning forever. Show the error and let the user retry instead.
  retry: (_, _) => null,
);

/// The signed-in uid. Only read below the startup gate.
final uidProvider = Provider<String>(
  (ref) => ref.watch(startupProvider).requireValue.uid,
);

final leagueProvider = StreamProvider<League>(
  (ref) => ref.watch(repositoryProvider).watchLeague(),
);

final isAdminProvider = Provider<bool>(
  (ref) =>
      ref.watch(leagueProvider).value?.isAdmin(ref.watch(uidProvider)) ?? false,
);

final isMemberProvider = Provider<bool>(
  (ref) =>
      ref.watch(leagueProvider).value?.isMember(ref.watch(uidProvider)) ??
      false,
);

/// Season picked in the app bar. Null means the current season.
class SelectedSeason extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? season) => state = season;
}

final selectedSeasonProvider = NotifierProvider<SelectedSeason, String?>(
  SelectedSeason.new,
);

/// The season being viewed.
final seasonProvider = Provider<String?>((ref) {
  final league = ref.watch(leagueProvider).value;
  if (league == null) return null;
  final picked = ref.watch(selectedSeasonProvider);
  return picked != null && league.seasons.contains(picked)
      ? picked
      : league.currentSeason;
});

final viewingCurrentSeasonProvider = Provider<bool>(
  (ref) =>
      ref.watch(seasonProvider) ==
      ref.watch(leagueProvider).value?.currentSeason,
);

final clubsForSeasonProvider = StreamProvider.family<List<Team>, String>(
  (ref, season) => ref.watch(repositoryProvider).watchClubs(season),
);

final fixturesForSeasonProvider = StreamProvider.family<List<Fixture>, String>(
  (ref, season) => ref.watch(repositoryProvider).watchFixtures(season),
);

final fixturesProvider = Provider<AsyncValue<List<Fixture>>>((ref) {
  final season = ref.watch(seasonProvider);
  if (season == null) {
    return ref.watch(leagueProvider).isLoading
        ? const AsyncLoading()
        : const AsyncData([]);
  }
  return ref.watch(fixturesForSeasonProvider(season));
});

final standingsProvider = Provider<AsyncValue<List<Standing>>>((ref) {
  final season = ref.watch(seasonProvider);
  if (season == null) {
    return ref.watch(leagueProvider).isLoading
        ? const AsyncLoading()
        : const AsyncData([]);
  }
  final clubs = ref.watch(clubsForSeasonProvider(season));
  final fixtures = ref.watch(fixturesForSeasonProvider(season));
  if (clubs.hasError) return AsyncError(clubs.error!, clubs.stackTrace!);
  if (fixtures.hasError) {
    return AsyncError(fixtures.error!, fixtures.stackTrace!);
  }
  final c = clubs.value;
  final f = fixtures.value;
  if (c == null || f == null) return const AsyncLoading();
  return AsyncData(computeStandings(c, f));
});

/// New players can join until the current season's fixtures are made.
final canJoinProvider = Provider<bool>((ref) {
  final league = ref.watch(leagueProvider).value;
  if (league == null || league.isMember(ref.watch(uidProvider))) return false;
  final current = league.currentSeason;
  if (current == null) return true;
  return ref.watch(fixturesForSeasonProvider(current)).value?.isEmpty ?? false;
});
