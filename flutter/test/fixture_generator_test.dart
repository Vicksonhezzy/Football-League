import 'package:flutter_test/flutter_test.dart';
import 'package:sbc_league/core/fixture_generator.dart';
import 'package:sbc_league/models/team.dart';

List<Team> teams(int n) => [
  for (var i = 0; i < n; i++) Team(name: 'T$i', logo: 'l$i', ownerUid: 'u$i'),
];

void main() {
  for (final n in [2, 3, 4, 5, 6, 7, 10]) {
    group('$n teams', () {
      test('single round-robin: every pair meets exactly once', () {
        final rounds = roundRobin(teams(n), doubleRound: false);
        final pairs = [
          for (final r in rounds)
            for (final (h, a) in r) ({h.name, a.name}),
        ];
        expect(pairs.length, n * (n - 1) ~/ 2);
        final unique = pairs.map((p) => (p.toList()..sort()).join('-')).toSet();
        expect(unique.length, pairs.length);
      });

      test('double round-robin: every ordered pair exactly once', () {
        final rounds = roundRobin(teams(n));
        final ordered = [
          for (final r in rounds)
            for (final (h, a) in r) '${h.name}>${a.name}',
        ];
        expect(ordered.length, n * (n - 1));
        expect(ordered.toSet().length, ordered.length);
      });

      test('nobody plays twice in one round', () {
        for (final r in roundRobin(teams(n))) {
          final names = [
            for (final (h, a) in r) ...[h.name, a.name],
          ];
          expect(names.toSet().length, names.length);
        }
      });

      test('home and away are reasonably balanced', () {
        final home = <String, int>{};
        for (final r in roundRobin(teams(n), doubleRound: false)) {
          for (final (h, _) in r) {
            home[h.name] = (home[h.name] ?? 0) + 1;
          }
        }
        final counts = [for (final t in teams(n)) home[t.name] ?? 0];
        final spread =
            counts.reduce((a, b) => a > b ? a : b) -
            counts.reduce((a, b) => a < b ? a : b);
        expect(spread, lessThanOrEqualTo(2), reason: '$counts');
      });
    });
  }

  test('fewer than two teams gives nothing', () {
    expect(roundRobin(teams(1)), isEmpty);
  });

  test('matchDays skips weekends', () {
    // 2025-01-03 is a Friday.
    final days = matchDays(DateTime(2025, 1, 3), DateTime(2025, 1, 7));
    expect(days, [
      DateTime(2025, 1, 3),
      DateTime(2025, 1, 6),
      DateTime(2025, 1, 7),
    ]);
    expect(
      matchDays(
        DateTime(2025, 1, 3),
        DateTime(2025, 1, 7),
        skipWeekends: false,
      ).length,
      5,
    );
  });

  test('generateFixtures stays in range, in round order, on weekdays', () {
    final start = DateTime(2025, 2, 1);
    final end = DateTime(2025, 5, 31);
    final fixtures = generateFixtures(teams: teams(6), start: start, end: end);

    expect(fixtures.length, 30);
    for (var i = 1; i < fixtures.length; i++) {
      expect(fixtures[i].round! >= fixtures[i - 1].round!, isTrue);
      expect(!fixtures[i].dateTime.isBefore(fixtures[i - 1].dateTime), isTrue);
    }
    for (final f in fixtures) {
      expect(f.dateTime.isBefore(start), isFalse);
      expect(f.dateTime.isAfter(end), isFalse);
      expect(f.dateTime.weekday, lessThan(DateTime.saturday));
      expect(f.homeOwner, isNotNull);
    }
    // Plenty of days, so each round gets its own.
    final daysPerRound = <int, Set<DateTime>>{};
    for (final f in fixtures) {
      (daysPerRound[f.round!] ??= {}).add(f.dateTime);
    }
    expect(daysPerRound.values.every((d) => d.length == 1), isTrue);
    expect(daysPerRound.values.map((d) => d.single).toSet().length, 10);
  });

  test('generateFixtures rejects an empty range', () {
    // A Saturday-to-Sunday range has no weekdays.
    expect(
      () => generateFixtures(
        teams: teams(4),
        start: DateTime(2025, 1, 4),
        end: DateTime(2025, 1, 5),
      ),
      throwsArgumentError,
    );
  });
}
