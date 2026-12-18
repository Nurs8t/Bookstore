import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/order.dart';

abstract interface class CloudStore {
  Future<void> saveUser({required String email, required String fullName, required bool isNew});

  Future<void> saveOrder(OrderRecord order);
}

class FirestoreCloudStore implements CloudStore {
  FirestoreCloudStore({FirebaseFirestore? db, FirebaseAuth? auth})
      : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  DocumentReference<Map<String, dynamic>>? get _userDoc {
    final uid = _auth.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  @override
  Future<void> saveUser({required String email, required String fullName, required bool isNew}) async {
    final doc = _userDoc;
    if (doc == null) return;
    await doc.set({
      'email': email,
      'fullName': fullName,
      'lastLoginAt': FieldValue.serverTimestamp(),
      if (isNew) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  @override
  Future<void> saveOrder(OrderRecord order) async {
    final doc = _userDoc;
    if (doc == null) return;
    await doc.collection('orders').add({
      ...order.toCloudMap(),
      'serverTime': FieldValue.serverTimestamp(),
    });
  }
}
