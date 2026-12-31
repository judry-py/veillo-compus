import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contrôleur singleton qui gère et persiste le mode de thème (Système, Clair, Sombre).
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final ThemeController instance = ThemeController._();

  static const _key = 'theme_mode_v1';
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Charge la préférence sauvegardée au démarrage de l'app.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final val = prefs.getString(_key);
      if (val == 'light') {
        _themeMode = ThemeMode.light;
      } else if (val == 'dark') {
        _themeMode = ThemeMode.dark;
      } else {
        _themeMode = ThemeMode.system;
      }
    } catch (_) {
      _themeMode = ThemeMode.system;
    }
    notifyListeners();
  }

  /// Met à jour le mode et persiste le choix.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      final String val;
      switch (mode) {
        case ThemeMode.light:
          val = 'light';
        case ThemeMode.dark:
          val = 'dark';
        case ThemeMode.system:
          val = 'system';
      }
      await prefs.setString(_key, val);
    } catch (_) {
      // Échec silencieux, l'état mémoire reste valide pour la session.
    }
  }
}
