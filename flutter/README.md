# SBC League (original Flutter app)

A small private football league for a group of friends. Each player registers a club and picks a badge. An admin generates a home-and-away schedule, scores are entered as matches happen, and everyone sees a live table with recent form. Push notifications announce scores and match days.

Built with Flutter (Material 3), Riverpod, Firebase Auth, Cloud Firestore, Cloud Messaging and Cloud Functions.

## How it works

- **Identity.** Each install signs in anonymously with Firebase Auth, which gives it a stable uid on Android and iOS. Reinstalling the app gives a new uid.
- **The table is computed, not stored.** Every stat (P, W, D, L, GD, Pts, form) is recalculated from the season's fixtures each time they change (`lib/core/standings.dart`). The table can't drift out of sync, and correcting a result fixes the table automatically. Live scores count as they happen.
- **Fixtures.** Circle-method round-robin, home and away by default, with byes for an odd number of clubs (`lib/core/fixture_generator.dart`). Rounds are spread evenly across the chosen dates, weekdays only by default.
- **Roles.** Whoever creates the league becomes its first admin. Admins start seasons, make fixtures, send match-day reminders and can correct any result. The two players in a match can enter its score until it's marked full time. `firestore.rules` enforces all of this.
- **Notifications.** The app only *receives*. Two Cloud Functions in `functions/index.js` send to the `all` topic through the Admin SDK (FCM HTTP v1): one when a score changes or a match ends, one when an admin queues a reminder in `announcements`. No server key ships with the app.

## Data layout

The app uses the same collections as v1, so existing data still loads:

| Path | Contents |
| --- | --- |
| `utils/utils000` | The league: `seasons`, `users` (uids), `listOfTeams`, `admins` |
| `table/{season}/table/{id}` | Clubs taking part in a season (`club`, `logo`, `ownerUid`) |
| `fixtures/{season}/fixtures/{id}` | Matches |
| `announcements/{id}` | Match-day reminders for the `announce` function |

## Project layout

```
lib/
  core/       pure logic: standings, fixture generator, seasons, theme
  models/     Team, League, Fixture, Standing
  data/       LeagueRepository (all Firestore access), push notifications
  providers.dart   Riverpod providers
  ui/         screens, bottom sheets and widgets
functions/    Cloud Functions (Node 22)
firestore.rules
test/         unit tests for the logic and models
```

## Running

Run everything below from this `flutter/` folder.

```bash
cd flutter
flutter pub get
flutter test
flutter run
```

### Against local emulators (no production data touched)

```bash
cd functions && npm install && cd ..
firebase emulators:start --only auth,firestore
flutter run --dart-define=USE_FIREBASE_EMULATOR=true
```

## One-time Firebase setup

Do these in the [Firebase console](https://console.firebase.google.com/project/sbc-league) for project `sbc-league`:

1. **Authentication → Sign-in method → enable Anonymous.**
2. **Deploy the rules and functions.** Functions need the Blaze (pay-as-you-go) plan. A league this size stays well inside the free allowance.
   ```bash
   firebase deploy --only firestore:rules,functions
   ```
3. **Delete the old `apiKey` collection** in Firestore, and **disable the legacy Cloud Messaging API** (Project settings → Cloud Messaging) if it's still listed. v1 stored a server key there that every client could read, so treat that key as leaked.
4. **Make yourself admin of the existing league.** v1 data has no `admins` field. Open the app, go to *menu → Your player ID*, copy the ID, then in Firestore edit `utils/utils000` and add an array field `admins` containing it.
5. **iOS only.** Add `ios/Runner/GoogleService-Info.plist` (or run `flutterfire configure`), and upload an APNs key under Project settings → Cloud Messaging so iOS can receive pushes.

### Upgrading from v1

Players registered in v1 were identified by Android build fingerprint, which isn't unique per phone. After upgrading, they appear as spectators. Their clubs, fixtures and results are all kept, and the table is rebuilt from those results. Clubs registered in v1 have no owner, so only admins can enter their scores.
