import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/article.dart';

class NewsRepository {
  NewsRepository([FirebaseFirestore? db])
      : _col = (db ?? FirebaseFirestore.instance).collection('articles');

  final CollectionReference<Map<String, dynamic>> _col;

  Query<Map<String, dynamic>> _domainQuery(String domainId, int limit) => _col
      .where('domain', isEqualTo: domainId)
      .orderBy('published_at', descending: true)
      .limit(limit);

  Stream<List<Article>> watchByDomain(String domainId, {int limit = 50}) =>
      _domainQuery(domainId, limit).snapshots().map((snap) {
        debugPrint(
          'Firestore articles ($domainId): ${snap.size} document(s), '
          'source=${snap.metadata.isFromCache ? 'cache' : 'serveur'}',
        );
        return snap.docs.map((d) => Article.fromMap(d.id, d.data())).toList();
      });

  Future<void> refresh(String domainId, {int limit = 50}) =>
      _domainQuery(domainId, limit).get(const GetOptions(source: Source.server));

  Future<Article?> getById(String id) async {
    final doc = await _col.doc(id).get();
    final data = doc.data();
    return data == null ? null : Article.fromMap(doc.id, data);
  }
}
