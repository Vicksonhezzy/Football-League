/// A club in the league: the name a player chose and the badge they picked.
class Team {
  const Team({required this.name, required this.logo, this.ownerUid});

  final String name;

  /// Badge slug, e.g. `man_city` → `assets/club_logos/man_city.png`.
  final String logo;

  /// Firebase Auth uid of the player who runs this club. Null for clubs
  /// registered before accounts existed.
  final String? ownerUid;

  /// Entry in the league document's `listOfTeams`.
  factory Team.fromJson(Map<String, dynamic> json) => Team(
    name: (json['name'] ?? json['club'] ?? '') as String,
    logo: (json['logo'] ?? '') as String,
    ownerUid: json['ownerUid'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'logo': logo,
    if (ownerUid != null) 'ownerUid': ownerUid,
  };

  /// Document in `table/{season}/table`, which lists the clubs in a season.
  /// Stats are computed from fixtures, so only identity is stored.
  Map<String, dynamic> toSeasonClubJson() => {
    'club': name,
    'logo': logo,
    if (ownerUid != null) 'ownerUid': ownerUid,
  };
}
