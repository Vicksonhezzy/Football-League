import '../models/fixture.dart';
import '../models/team.dart';

/// Round-robin pairings using the circle method.
///
/// Each round, every team plays at most once. With an odd number of teams one
/// team rests each round. A single round-robin has every pair meet once;
/// [doubleRound] adds a second half with home and away swapped.
List<List<(T home, T away)>> roundRobin<T extends Object>(
  List<T> teams, {
  bool doubleRound = true,
}) {
  if (teams.length < 2) return [];

  final slots = <T?>[...teams];
  if (slots.length.isOdd) slots.add(null); // null = bye
  final n = slots.length;

  final firstHalf = <List<(T, T)>>[];
  for (var r = 0; r < n - 1; r++) {
    final round = <(T, T)>[];
    for (var i = 0; i < n ~/ 2; i++) {
      final a = slots[i];
      final b = slots[n - 1 - i];
      if (a == null || b == null) continue;
      // Alternate venues so nobody plays every match at home.
      final swap = i == 0 ? r.isOdd : i.isOdd;
      round.add(swap ? (b, a) : (a, b));
    }
    firstHalf.add(round);
    // Keep the first slot fixed and rotate the rest one step.
    slots.insert(1, slots.removeLast());
  }

  if (!doubleRound) return firstHalf;
  return [
    ...firstHalf,
    for (final round in firstHalf) [for (final (h, a) in round) (a, h)],
  ];
}

/// Calendar days from [start] to [end] inclusive, optionally without weekends.
List<DateTime> matchDays(
  DateTime start,
  DateTime end, {
  bool skipWeekends = true,
}) {
  final days = <DateTime>[];
  for (
    var d = DateTime(start.year, start.month, start.day);
    !d.isAfter(end);
    d = DateTime(d.year, d.month, d.day + 1)
  ) {
    if (skipWeekends &&
        (d.weekday == DateTime.saturday || d.weekday == DateTime.sunday)) {
      continue;
    }
    days.add(d);
  }
  return days;
}

/// Full schedule for [teams] between [start] and [end].
///
/// Rounds are spread evenly over the available days in order, so round 1
/// always comes before round 2 and nobody plays twice on one day unless there
/// are more rounds than days.
List<Fixture> generateFixtures({
  required List<Team> teams,
  required DateTime start,
  required DateTime end,
  bool doubleRound = true,
  bool skipWeekends = true,
}) {
  if (teams.length < 2) {
    throw ArgumentError('At least two clubs are needed to make fixtures.');
  }
  final days = matchDays(start, end, skipWeekends: skipWeekends);
  if (days.isEmpty) {
    throw ArgumentError('There are no match days in that date range.');
  }

  final rounds = roundRobin(teams, doubleRound: doubleRound);
  return [
    for (var r = 0; r < rounds.length; r++)
      for (final (home, away) in rounds[r])
        Fixture(
          homeClub: home.name,
          awayClub: away.name,
          homeLogo: home.logo,
          awayLogo: away.logo,
          dateTime: days[r * days.length ~/ rounds.length],
          round: r + 1,
          homeOwner: home.ownerUid,
          awayOwner: away.ownerUid,
        ),
  ];
}
