import 'package:flutter_test/flutter_test.dart';
import 'package:sbc_league/core/standings.dart';
import 'package:sbc_league/models/fixture.dart';
import 'package:sbc_league/models/standing.dart';
import 'package:sbc_league/models/team.dart';

const clubs = [
  Team(name: 'Lions', logo: 'chelsea'),
  Team(name: 'Tigers', logo: 'arsenal'),
  Team(name: 'Bears', logo: 'napoli'),
];

Fixture match(
  String home,
  int hs,
  String away,
  int as,
  int day, {
  bool played = true,
  bool started = true,
}) => Fixture(
  homeClub: home,
  awayClub: away,
  homeLogo: '',
  awayLogo: '',
  dateTime: DateTime(2025, 1, day),
  homeScore: hs,
  awayScore: as,
  played: played,
  started: started,
);

Standing row(List<Standing> table, String club) =>
    table.firstWhere((s) => s.club == club);

void main() {
  test('empty fixtures give an all-zero table sorted by name', () {
    final table = computeStandings(clubs, []);
    expect(table.map((s) => s.club), ['Bears', 'Lions', 'Tigers']);
    expect(table.every((s) => s.played == 0 && s.points == 0), isTrue);
    expect(table.map((s) => s.position), [1, 2, 3]);
  });

  test('wins, draws and losses add up', () {
    final table = computeStandings(clubs, [
      match('Lions', 2, 'Tigers', 1, 1),
      match('Tigers', 0, 'Bears', 0, 2),
      match('Bears', 1, 'Lions', 3, 3),
    ]);

    final lions = row(table, 'Lions');
    expect([lions.played, lions.won, lions.drawn, lions.lost], [2, 2, 0, 0]);
    expect(
      [lions.goalsFor, lions.goalsAgainst, lions.goalDifference],
      [5, 2, 3],
    );
    expect(lions.points, 6);

    final tigers = row(table, 'Tigers');
    expect(
      [tigers.won, tigers.drawn, tigers.lost, tigers.points],
      [0, 1, 1, 1],
    );

    expect(table.first.club, 'Lions');
  });

  test('unplayed fixtures are ignored, live ones count', () {
    final table = computeStandings(clubs, [
      match('Lions', 0, 'Tigers', 0, 1, played: false, started: false),
      match('Bears', 1, 'Tigers', 0, 2, played: false, started: true),
    ]);
    expect(row(table, 'Lions').played, 0);
    expect(row(table, 'Bears').points, 3);
  });

  test('correcting a result just changes the input', () {
    final before = computeStandings(clubs, [match('Lions', 1, 'Tigers', 0, 1)]);
    final after = computeStandings(clubs, [match('Lions', 1, 'Tigers', 1, 1)]);
    expect(row(before, 'Lions').points, 3);
    expect(row(after, 'Lions').points, 1);
    expect(row(after, 'Tigers').points, 1);
    expect(row(after, 'Lions').won, 0);
  });

  test('ties break on goal difference, then goals scored, then name', () {
    final table = computeStandings(clubs, [
      match('Lions', 3, 'Bears', 1, 1), // Lions +2, 3 scored
      match('Tigers', 2, 'Bears', 0, 2), // Tigers +2, 2 scored
    ]);
    expect(table.map((s) => s.club).take(2), ['Lions', 'Tigers']);
  });

  test('form keeps the last five in date order, oldest first', () {
    final fixtures = [
      for (var d = 1; d <= 7; d++)
        // Lions lose on days 1-2, win on days 3-6, draw on day 7.
        d < 3
            ? match('Lions', 0, 'Tigers', 1, d)
            : d < 7
            ? match('Lions', 2, 'Tigers', 0, d)
            : match('Lions', 1, 'Tigers', 1, d),
    ].reversed; // input order must not matter
    final lions = row(computeStandings(clubs, fixtures), 'Lions');
    expect(lions.form, [
      MatchResult.win,
      MatchResult.win,
      MatchResult.win,
      MatchResult.win,
      MatchResult.draw,
    ]);
  });

  test('fixtures for unknown clubs are skipped', () {
    final table = computeStandings(clubs, [match('Lions', 5, 'Ghosts', 0, 1)]);
    expect(row(table, 'Lions').played, 0);
  });
}
