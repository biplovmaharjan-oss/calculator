import 'package:cloud_firestore/cloud_firestore.dart';

/// One saved calculation, stored at `users/{uid}/history/{id}`.
class HistoryEntry {
  const HistoryEntry({
    required this.id,
    required this.expression,
    required this.result,
    required this.createdAt,
  });

  final String id;
  final String expression;
  final String result;
  final DateTime? createdAt;

  factory HistoryEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data() ?? const <String, dynamic>{};
    return HistoryEntry(
      id: doc.id,
      expression: (data['expression'] as String?) ?? '',
      result: (data['result'] as String?) ?? '',
      // Null while the server timestamp is still pending locally.
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
        'expression': expression,
        'result': result,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
