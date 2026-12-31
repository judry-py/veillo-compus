import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mémorise localement les IDs des articles déjà ouverts.
/// Utilise SharedPreferences (déjà présent dans le projet).
class ReadStatus extends ChangeNotifier {
  ReadStatus._();
  static final ReadStatus instance = ReadStatus._();

  static const _key = 'read_ids_v1';
  final Set<String> _ids = {};

  bool isRead(String id) => _ids.contains(id);

  /// À appeler une fois au démarrage, dans main(), après BookmarksRepository.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_key) ?? [];
      _ids.addAll(list);
    } catch (_) {
      // En cas d'erreur de lecture, on repart simplement de zéro.
    }
    notifyListeners();
  }

  Future<void> markRead(String id) async {
    if (_ids.contains(id)) return; // déjà marqué, pas d'écriture inutile
    _ids.add(id);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, _ids.toList());
    } catch (_) {
      // L'écriture a échoué : pas grave, la session en mémoire reste correcte.
    }
  }
}
