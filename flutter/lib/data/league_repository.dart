import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../core/season.dart';
import '../models/fixture.dart';
import '../models/league.dart';
import '../models/team.dart';

/// A problem worth showing to the user as-is.
class LeagueException implements Exception {
  const LeagueException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// All Firestore access. Uses the collections the original app created:
///
/// * `utils/utils000` – the league: seasons, players, clubs, admins
/// * `table/{season}/table` – clubs taking part in a season
/// * `fixtures/{season}/fixtures` – matches
/// * `announcements` – match-day reminders, sent as pushes by a Cloud Function
class LeagueRepository {
  LeagueRepository(this._db);

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _leagueDoc =>
      _db.collection('utils').doc('utils000');

  CollectionReference<Map<String, dynamic>> _clubs(String season) =>
      _db.collection('table').doc(season).collection('table');

  CollectionReference<Map<String, dynamic>> _fixtures(String season) =>
      _db.collection('fixtures').doc(season).collection('fixtures');

  Stream<League> watchLeague() => _leagueDoc.snapshots().map(
    (s) => s.exists ? League.fromJson(s.data()!) : League.empty,
  );

  Stream<List<Team>> watchClubs(String season) => _clubs(
    season,
  ).snapshots().map((q) => [for (final d in q.docs) Team.fromJson(d.data())]);

  Stream<List<Fixture>> watchFixtures(String season) => _fixtures(season)
      .orderBy('dateTime')
      .snapshots()
      .map(
        (q) => [for (final d in q.docs) Fixture.fromJson(d.data(), id: d.id)],
      );

  /// Adds the player's club to the league and to the current season.
  /// Whoever creates the league becomes its first admin.
  Future<void> joinLeague({
    required String uid,
    required String clubName,
    required String logo,
  }) async {
    final name = clubName.trim();
    await _db.runTransaction((tx) async {
      final snap = await tx.get(_leagueDoc);
      final league = snap.exists ? League.fromJson(snap.data()!) : League.empty;

      if (league.isMember(uid)) return;
      if (league.isLogoTaken(logo)) {
        throw const LeagueException(
          'Someone just took that badge. Please pick another.',
        );
      }
      if (league.isNameTaken(name)) {
        throw const LeagueException('A club with that name already exists.');
      }

      final season = league.currentSeason ?? nextSeasonLabel(null);
      final team = Team(name: name, logo: logo, ownerUid: uid);

      tx.set(
        _leagueDoc,
        league
            .copyWith(
              seasons: league.seasons.isEmpty ? [season] : league.seasons,
              users: [...league.users, uid],
              teams: [...league.teams, team],
              admins: snap.exists ? league.admins : [uid],
            )
            .toJson(),
      );
      tx.set(_clubs(season).doc(uid), team.toSeasonClubJson());
    });
  }

  /// Starts the next season with every club in the league. Returns its label.
  Future<String> startNewSeason(League league) async {
    final season = nextSeasonLabel(league.currentSeason);
    if (league.seasons.contains(season)) {
      throw LeagueException('Season $season already exists.');
    }
    final batch = _db.batch();
    batch.update(_leagueDoc, {
      'seasons': FieldValue.arrayUnion([season]),
    });
    for (final team in league.teams) {
      final doc = team.ownerUid == null
          ? _clubs(season).doc()
          : _clubs(season).doc(team.ownerUid);
      batch.set(doc, team.toSeasonClubJson());
    }
    await batch.commit();
    return season;
  }

  Future<void> saveFixtures(String season, List<Fixture> fixtures) async {
    final existing = await _fixtures(season).limit(1).get();
    if (existing.docs.isNotEmpty) {
      throw LeagueException('Season $season already has fixtures.');
    }
    // Firestore batches hold at most 500 writes.
    for (var i = 0; i < fixtures.length; i += 500) {
      final batch = _db.batch();
      for (final f in fixtures.skip(i).take(500)) {
        batch.set(_fixtures(season).doc(), f.toJson());
      }
      await batch.commit();
    }
  }

  /// Sets the score. The table and score notifications follow from this one
  /// write: the app recomputes the table, and a Cloud Function sends the push.
  Future<void> setScore({
    required String season,
    required String fixtureId,
    required int homeScore,
    required int awayScore,
    required bool fullTime,
  }) => _fixtures(season).doc(fixtureId).update({
    'homeScore': homeScore,
    'awayScore': awayScore,
    'played': fullTime,
    'started': true,
  });

  /// Queues a match-day push to everyone (sent by the `announce` function).
  Future<void> sendMatchDayReminder(Fixture fixture, String uid) =>
      _db.collection('announcements').add({
        'title': 'Match day',
        'body':
            '${fixture.homeClub} vs ${fixture.awayClub} · '
            '${DateFormat('EEE d MMM').format(fixture.dateTime)}',
        'fixtureId': fixture.id,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
}
