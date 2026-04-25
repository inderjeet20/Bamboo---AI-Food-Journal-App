import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreSyncService {
  FirestoreSyncService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _doc(String userId) {
    return _firestore.collection('users').doc(userId);
  }

  Future<Map<String, dynamic>?> fetchState(String userId) async {
    final snapshot = await _doc(userId).get();
    if (!snapshot.exists) {
      return null;
    }
    return snapshot.data();
  }

  Future<void> saveState(String userId, Map<String, dynamic> state) async {
    await _doc(userId).set({
      ...state,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
