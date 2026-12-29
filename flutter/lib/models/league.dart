import 'team.dart';

/// The single league document (`utils/utils000`).
class League {
  const League({
    required this.seasons,
    required this.users,
    required this.teams,
    required this.admins,
  });

  static const empty = League(seasons: [], users: [], teams: [], admins: []);

  /// Season labels, oldest first. The last one is the current season.
  final List<String> seasons;

  /// Uids of registered players.
  final List<String> users;

  final List<Team> teams;

  /// Uids allowed to create seasons, generate fixtures and correct results.
  final List<String> admins;

  factory League.fromJson(Map<String, dynamic> json) => League(
    seasons: [for (final s in json['seasons'] as List? ?? const []) '$s'],
    users: [for (final u in json['users'] as List? ?? const []) '$u'],
    teams: [
      for (final t in json['listOfTeams'] as List? ?? const [])
        Team.fromJson(Map<String, dynamic>.from(t as Map)),
    ],
    admins: [for (final a in json['admins'] as List? ?? const []) '$a'],
  );

  Map<String, dynamic> toJson() => {
    'seasons': seasons,
    'users': users,
    'listOfTeams': [for (final t in teams) t.toJson()],
    'admins': admins,
  };

  String? get currentSeason => seasons.isEmpty ? null : seasons.last;

  bool isAdmin(String uid) => admins.contains(uid);

  bool isMember(String uid) => users.contains(uid);

  bool isLogoTaken(String logo) => teams.any((t) => t.logo == logo);

  bool isNameTaken(String name) => teams.any(
    (t) => t.name.trim().toLowerCase() == name.trim().toLowerCase(),
  );

  Team? teamOf(String uid) {
    for (final t in teams) {
      if (t.ownerUid == uid) return t;
    }
    return null;
  }

  League copyWith({
    List<String>? seasons,
    List<String>? users,
    List<Team>? teams,
    List<String>? admins,
  }) => League(
    seasons: seasons ?? this.seasons,
    users: users ?? this.users,
    teams: teams ?? this.teams,
    admins: admins ?? this.admins,
  );
}
