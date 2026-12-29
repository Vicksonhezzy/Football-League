enum MatchResult { loss, draw, win }

/// One row of the league table. Always computed from fixtures, never stored.
class Standing {
  const Standing({
    required this.position,
    required this.club,
    required this.logo,
    required this.played,
    required this.won,
    required this.drawn,
    required this.lost,
    required this.goalsFor,
    required this.goalsAgainst,
    required this.form,
  });

  final int position;
  final String club;
  final String logo;
  final int played;
  final int won;
  final int drawn;
  final int lost;
  final int goalsFor;
  final int goalsAgainst;

  /// Up to the last five results, oldest first.
  final List<MatchResult> form;

  int get goalDifference => goalsFor - goalsAgainst;

  int get points => won * 3 + drawn;
}
