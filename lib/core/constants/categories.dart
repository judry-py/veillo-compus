import 'package:flutter/material.dart';

class CategoryInfo {
  final String label;
  final Color color;
  final Color darkColor;

  const CategoryInfo(this.label, this.color, [Color? darkColor])
      : darkColor = darkColor ?? const Color(0xFF9AC4A9);

  Color colorFor(Brightness brightness) =>
      brightness == Brightness.dark ? darkColor : color;
}

// Catégories exactes par domaine (contraste WCAG AA en mode clair et sombre).
const Map<String, CategoryInfo> categories = {
  // info
  'IA': CategoryInfo('IA', Color(0xFFB4530F), Color(0xFFF29B63)),
  'Cyber': CategoryInfo('Cyber', Color(0xFF991B1B), Color(0xFFFCA5A5)),
  'Développement': CategoryInfo('Développement', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  // gestion
  'RH': CategoryInfo('RH', Color(0xFF7C2D12), Color(0xFFFDBA74)),
  'Management': CategoryInfo('Management', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  'Projets': CategoryInfo('Projets', Color(0xFF1D4ED8), Color(0xFF93C5FD)),
  // finance
  'SYSCOHADA': CategoryInfo('SYSCOHADA', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  'Banque': CategoryInfo('Banque', Color(0xFFB4530F), Color(0xFFF29B63)),
  'BEAC/COBAC': CategoryInfo('BEAC/COBAC', Color(0xFF1E3A8A), Color(0xFF93C5FD)),
  // commerce
  'Marketing': CategoryInfo('Marketing', Color(0xFFB4530F), Color(0xFFF29B63)),
  'Commerce': CategoryInfo('Commerce', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  'Transport': CategoryInfo('Transport', Color(0xFF3F6212), Color(0xFFBEF264)),
  // droit
  'OHADA': CategoryInfo('OHADA', Color(0xFF7F1D1D), Color(0xFFFCA5A5)),
  'Public': CategoryInfo('Public', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  'Privé': CategoryInfo('Privé', Color(0xFF5B21B6), Color(0xFFC4B5FD)),
  // sante
  'Santé publique': CategoryInfo('Santé publique', Color(0xFF0F4C3A), Color(0xFF86EFAC)),
  'Soins': CategoryInfo('Soins', Color(0xFF0E7490), Color(0xFF67E8F9)),
  'Prévention': CategoryInfo('Prévention', Color(0xFFB4530F), Color(0xFFF29B63)),
};

CategoryInfo categoryInfo(String key) =>
    categories[key] ??
    CategoryInfo(
      key.isEmpty ? 'Actualité' : key,
      const Color(0xFF0F4C3A),
      const Color(0xFF86EFAC),
    );
