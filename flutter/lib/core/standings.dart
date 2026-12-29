import '../models/fixture.dart';
import '../models/standing.dart';
import '../models/team.dart';

/// Builds the ranked league table for [clubs] from [fixtures].
///
/// Every stat is derived from the fixtures each time, so the table can't drift
/// out of sync, and correcting a result fixes the table automatically.
/// Fixtures naming a club that isn't in [clubs] are ignored.
List<Standing> computeStandings(
  Iterable<Team> clubs,
  Iterable<Fixture> fixtures,
) {
  final tallies = {for (final c in clubs) c.name: _Tally(c.name, c.logo)};

  // Oldest first, so form ends with the most recent result.
  final counted = fixtures.where((f) => f.counts).toList()
    ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  for (final f in counted) {
    final home = tallies[f.homeClub];
    final away = tallies[f.awayClub];
    if (home == null || away == null) continue;
    home.add(f.homeScore, f.awayScore);
    away.add(f.awayScore, f.homeScore);
  }

  final ranked = tallies.values.toList()..sort(_compare);
  return [for (var i = 0; i < ranked.length; i++) ranked[i].toStanding(i + 1)];
}

/// Points, then goal difference, then goals scored, then club name.
int _compare(_Tally a, _Tally b) {
  if (a.points != b.points) return b.points - a.points;
  if (a.goalDifference != b.goalDifference) {
    return b.goalDifference - a.goalDifference;
  }
  if (a.goalsFor != b.goalsFor) return b.goalsFor - a.goalsFor;
  return a.club.toLowerCase().compareTo(b.club.toLowerCase());
}

class _Tally {
  _Tally(this.club, this.logo);

  final String club;
  final String logo;
  int won = 0, drawn = 0, lost = 0, goalsFor = 0, goalsAgainst = 0;
  final List<MatchResult> results = [];

  int get points => won * 3 + drawn;
  int get goalDifference => goalsFor - goalsAgainst;

  void add(int scored, int conceded) {
    goalsFor += scored;
    goalsAgainst += conceded;
    if (scored > conceded) {
      won++;
      results.add(MatchResult.win);
    } else if (scored == conceded) {
      drawn++;
      results.add(MatchResult.draw);
    } else {
      lost++;
      results.add(MatchResult.loss);
    }
  }

  Standing toStanding(int position) => Standing(
    position: position,
    club: club,
    logo: logo,
    played: won + drawn + lost,
    won: won,
    drawn: drawn,
    lost: lost,
    goalsFor: goalsFor,
    goalsAgainst: goalsAgainst,
    form: results.length <= 5
        ? List.unmodifiable(results)
        : List.unmodifiable(results.sublist(results.length - 5)),
  );
}
