/// Badges players can pick for their club, by asset slug.
const clubLogoSlugs = [
  'ac_milan',
  'arsenal',
  'as_roma',
  'aston_villa',
  'atlanta',
  'atletico_madrid',
  'barcelona',
  'brighton',
  'chelsea',
  'everton',
  'inter_milan',
  'juventus',
  'liverpool',
  'lyon',
  'man_city',
  'man_u',
  'napoli',
  'newcastle',
  'psg',
  'real_madrid',
  'sevilla',
  'tottenham',
  'villarreal',
  'wolves',
];

const leagueLogoAsset = 'assets/club_logos/app_logo.png';

String clubLogoAsset(String slug) => 'assets/club_logos/$slug.png';
