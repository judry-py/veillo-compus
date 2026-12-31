import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../news/models/article.dart';

// Favoris stockés localement (article COMPLET, pas juste l'id) :
// ils restent lisibles sans connexion, même si Firestore ne les a plus.
// ChangeNotifier : les boutons et l'écran Favoris se mettent à jour seuls.
class BookmarksRepository extends ChangeNotifier {
  BookmarksRepository._();
  static final BookmarksRepository instance = BookmarksRepository._();

  static const _key = 'bookmarks_v1';
  final List<Article> _items = []; // le plus récent en premier

  List<Article> get items => List.unmodifiable(_items);

  bool isBookmarked(String id) => _items.any((a) => a.id == id);

  // À appeler une fois au démarrage (dans main)
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw != null) {
        final list = jsonDecode(raw) as List;
        _items
          ..clear()
          ..addAll(list.map((e) {
            final m = Map<String, dynamic>.from(e as Map);
            return Article.fromMap(m['id'] as String, m);
          }));
      }
    } catch (e, stack) {
      // Erreur de décodage JSON : on conserve la donnée brute dans SharedPreferences
      // et on laisse _items vide pour cette session. Les favoris ne sont PAS effacés.
      debugPrint('[BookmarksRepository] Erreur de chargement des favoris : $e\n$stack');
    }
    notifyListeners();
  }

  Future<void> toggle(Article article) async {
    final i = _items.indexWhere((a) => a.id == article.id);
    if (i >= 0) {
      _items.removeAt(i);
    } else {
      _items.insert(0, article);
    }
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final data = _items.map((a) => {'id': a.id, ...a.toMap()}).toList();
    await prefs.setString(_key, jsonEncode(data));
  }
}
