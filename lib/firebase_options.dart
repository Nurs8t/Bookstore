import 'package:firebase_core/firebase_core.dart';

// Бұл файлды `flutterfire configure` командасы нағыз баптаулармен ауыстырады.
// Ауыстырылмаса — қолданба Firebase-сіз (тек осы құрылғыдағы аккаунттармен) жұмыс істейді.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase бапталмаған: flutterfire configure іске қосыңыз');
}
