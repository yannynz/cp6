import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

import 'env.dart';

Future<void> configureFirebaseServices() async {
  if (!Env.useEmulators) {
    return;
  }

  const host = 'localhost';

  final firestore = FirebaseFirestore.instance;
  if (kIsWeb) {
    firestore.settings = const Settings(
      host: '$host:8080',
      sslEnabled: false,
      persistenceEnabled: false,
    );
  } else {
    firestore.useFirestoreEmulator(host, 8080);
  }

  final auth = FirebaseAuth.instance;
  await auth.useAuthEmulator(host, 9099);

  final storage = FirebaseStorage.instance;
  storage.useStorageEmulator(host, 9199);
}
