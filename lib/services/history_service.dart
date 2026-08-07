import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/history_entry.dart';

/// Reads and writes calculation history under `users/{uid}/history`.
///
/// Scoping by uid (rather than a flat collection with a userId field) means
/// the security rules stay trivial and one user can never read another's data.
class HistoryService {
  HistoryService({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : _db = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  static const int historyLimit = 100;

  String? get _uid => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? get _collection {
    final uid = _uid;
    if (uid == null) return null;
    return _db.collection('users').doc(uid).collection('history');
  }

  /// Live history for the signed-in user, newest first.
  Stream<List<HistoryEntry>> watchHistory() {
    final collection = _collection;
    if (collection == null) return Stream.value(const []);

    return collection
        .orderBy('createdAt', descending: true)
        .limit(historyLimit)
        .snapshots()
        .map((snap) => snap.docs.map(HistoryEntry.fromDoc).toList());
  }

  Future<void> add({required String expression, required String result}) async {
    final collection = _collection;
    if (collection == null) return;

    await collection.add(
      HistoryEntry(
        id: '',
        expression: expression,
        result: result,
        createdAt: null,
      ).toMap(),
    );
  }

  Future<void> delete(String id) async {
    await _collection?.doc(id).delete();
  }

  /// Clears history in batches — Firestore caps a write batch at 500 ops.
  Future<void> clearAll() async {
    final collection = _collection;
    if (collection == null) return;

    while (true) {
      final snap = await collection.limit(300).get();
      if (snap.docs.isEmpty) return;

      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snap.docs.length < 300) return;
    }
  }
}
