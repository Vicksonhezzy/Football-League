import 'package:flutter_test/flutter_test.dart';
import 'package:sbc_league/core/season.dart';
import 'package:sbc_league/models/fixture.dart';
import 'package:sbc_league/models/league.dart';
import 'package:sbc_league/models/team.dart';

void main() {
  group('season labels', () {
    test('format', () {
      expect(seasonLabel(2025), '2025-26');
      expect(seasonLabel(2099), '2099-00');
    });

    test('next season, including labels from the old app', () {
      expect(nextSeasonLabel('2025-26'), '2026-27');
      expect(nextSeasonLabel('2023-23'), '2024-25');
      expect(nextSeasonLabel(null, now: DateTime(2026, 3)), '2026-27');
    });
  });

  test('legacy fixture documents still parse', () {
    final f = Fixture.fromJson({
      'homeClub': 'A',
      'awayClub': 'B',
      'homeLogo': 'chelsea',
      'awayLogo': 'arsenal',
      'homeScore': 2,
      'awayScore': 1,
      'played': false,
      'dateTime': '2023-06-01T00:00:00.000',
    }, id: 'x');
    expect(f.started, isTrue, reason: 'a score was entered');
    expect(f.isLive, isTrue);
    expect(f.round, isNull);

    final unplayed = Fixture.fromJson({
      'homeClub': 'A',
      'awayClub': 'B',
      'homeLogo': '',
      'awayLogo': '',
      'homeScore': 0,
      'awayScore': 0,
      'played': false,
      'dateTime': '2023-06-01T00:00:00.000',
    });
    expect(unplayed.counts, isFalse);
  });

  test('fixture JSON round-trips', () {
    final f = Fixture(
      homeClub: 'A',
      awayClub: 'B',
      homeLogo: 'a',
      awayLogo: 'b',
      dateTime: DateTime(2025, 3, 4),
      homeScore: 1,
      awayScore: 2,
      played: true,
      started: true,
      round: 3,
      homeOwner: 'u1',
      awayOwner: 'u2',
    );
    final back = Fixture.fromJson(f.toJson());
    expect(back.toJson(), f.toJson());
  });

  test('legacy league document parses and has no admins', () {
    final league = League.fromJson({
      'seasons': ['2023-23'],
      'users': ['google/sdk_gphone/...'],
      'listOfTeams': [
        {'logo': 'chelsea', 'name': 'Blues'},
      ],
    });
    expect(league.currentSeason, '2023-23');
    expect(league.admins, isEmpty);
    expect(league.isLogoTaken('chelsea'), isTrue);
    expect(league.isNameTaken(' blues '), isTrue);
    expect(league.teams.single.ownerUid, isNull);
  });

  test('season club docs from the old app parse', () {
    final t = Team.fromJson({
      'position': 0,
      'club': 'Blues',
      'logo': 'chelsea',
      'points': 7,
    });
    expect(t.name, 'Blues');
    expect(t.logo, 'chelsea');
  });
}
