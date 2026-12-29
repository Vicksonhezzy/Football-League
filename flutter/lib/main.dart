import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';

/// `flutter run --dart-define=USE_FIREBASE_EMULATOR=true` talks to the local
/// emulators started by `firebase emulators:start` instead of production.
const _useEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Android reads its config from android/app/google-services.json.
  // For iOS, add ios/Runner/GoogleService-Info.plist (or run
  // `flutterfire configure` and pass DefaultFirebaseOptions.currentPlatform).
  await Firebase.initializeApp();

  if (_useEmulator) {
    // The Android emulator reaches the host machine at 10.0.2.2.
    final host = Platform.isAndroid ? '10.0.2.2' : 'localhost';
    await FirebaseAuth.instance.useAuthEmulator(host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
  }

  runApp(const ProviderScope(child: SbcLeagueApp()));
}
