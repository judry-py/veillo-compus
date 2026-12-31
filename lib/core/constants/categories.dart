import 'package:flutter/material.dart';

class CategoryInfo {
  final String label;
  final Color color;
  const CategoryInfo(this.label, this.color);
}

// Catégories exactes par domaine (avec contraste WCAG AA sur fond #FBF7F0).
const Map<String, CategoryInfo> categories = {
  // info
  'IA': CategoryInfo('IA', Color(0xFFB4530F)),
  'Cyber': CategoryInfo('Cyber', Color(0xFF991B1B)),
  'Développement': CategoryInfo('Développement', Color(0xFF0F4C3A)),
  // gestion
  'RH': CategoryInfo('RH', Color(0xFF7C2D12)),
  'Management': CategoryInfo('Management', Color(0xFF0F4C3A)),
  'Projets': CategoryInfo('Projets', Color(0xFF1D4ED8)),
  // finance
  'SYSCOHADA': CategoryInfo('SYSCOHADA', Color(0xFF0F4C3A)),
  'Banque': CategoryInfo('Banque', Color(0xFFB4530F)),
  'BEAC/COBAC': CategoryInfo('BEAC/COBAC', Color(0xFF1E3A8A)),
  // commerce
  'Marketing': CategoryInfo('Marketing', Color(0xFFB4530F)),
  'Commerce': CategoryInfo('Commerce', Color(0xFF0F4C3A)),
  'Transport': CategoryInfo('Transport', Color(0xFF3F6212)),
  // droit
  'OHADA': CategoryInfo('OHADA', Color(0xFF7F1D1D)),
  'Public': CategoryInfo('Public', Color(0xFF0F4C3A)),
  'Privé': CategoryInfo('Privé', Color(0xFF5B21B6)),
  // sante
  'Santé publique': CategoryInfo('Santé publique', Color(0xFF0F4C3A)),
  'Soins': CategoryInfo('Soins', Color(0xFF0E7490)),
  'Prévention': CategoryInfo('Prévention', Color(0xFFB4530F)),
};

CategoryInfo categoryInfo(String key) =>
    categories[key] ?? CategoryInfo(key.isEmpty ? 'Actualité' : key, const Color(0xFF0F4C3A));
