import 'package:flutter/material.dart';

/// Un domaine regroupe une ou plusieurs filières.
class FiliereDomain {
  final String id;
  final String name;
  final String tagline;
  final IconData icon;
  final List<String> categories;

  const FiliereDomain({
    required this.id,
    required this.name,
    required this.tagline,
    required this.icon,
    required this.categories,
  });
}

/// Une filière d'enseignement supérieur suivie par l'étudiant.
class Filiere {
  final String id;
  final String name;
  final String shortName;
  final String domainId;
  final String description;

  const Filiere({
    required this.id,
    required this.name,
    required this.shortName,
    required this.domainId,
    required this.description,
  });
}

const List<FiliereDomain> filiereDomains = [
  FiliereDomain(
    id: 'info',
    name: 'Informatique',
    tagline: 'IA, cybersécurité et développement',
    icon: Icons.terminal,
    categories: ['IA', 'Cyber', 'Développement'],
  ),
  FiliereDomain(
    id: 'gestion',
    name: 'Gestion',
    tagline: 'RH, management et conduite de projets',
    icon: Icons.insights_outlined,
    categories: ['RH', 'Management', 'Projets'],
  ),
  FiliereDomain(
    id: 'finance',
    name: 'Finance',
    tagline: 'SYSCOHADA, banque et régulation BEAC/COBAC',
    icon: Icons.account_balance_outlined,
    categories: ['SYSCOHADA', 'Banque', 'BEAC/COBAC'],
  ),
  FiliereDomain(
    id: 'commerce',
    name: 'Commerce',
    tagline: 'Marketing, commerce international et transport',
    icon: Icons.local_shipping_outlined,
    categories: ['Marketing', 'Commerce', 'Transport'],
  ),
  FiliereDomain(
    id: 'droit',
    name: 'Droit',
    tagline: 'OHADA, droit public et droit privé',
    icon: Icons.gavel,
    categories: ['OHADA', 'Public', 'Privé'],
  ),
  FiliereDomain(
    id: 'sante',
    name: 'Santé',
    tagline: 'Santé publique, soins infirmiers et prévention',
    icon: Icons.health_and_safety_outlined,
    categories: ['Santé publique', 'Soins', 'Prévention'],
  ),
];

const List<Filiere> filieres = [
  Filiere(
    id: 'informatique_gestion',
    name: 'Informatique de gestion',
    shortName: 'Info. de gestion',
    domainId: 'info',
    description:
        'Systèmes d\'information, développement et outils numériques des organisations.',
  ),
  Filiere(
    id: 'grh',
    name: 'GRH',
    shortName: 'GRH',
    domainId: 'gestion',
    description: 'Gestion des ressources humaines, recrutement et droit du travail.',
  ),
  Filiere(
    id: 'science_gestion',
    name: 'Science de gestion',
    shortName: 'Science de gestion',
    domainId: 'gestion',
    description: 'Stratégie, pilotage et organisation des entreprises.',
  ),
  Filiere(
    id: 'gestion_projets',
    name: 'Gestion des projets',
    shortName: 'Gestion de projets',
    domainId: 'gestion',
    description: 'Méthodes de conduite, planification et pilotage de projets.',
  ),
  Filiere(
    id: 'comptabilite_gestion',
    name: 'Comptabilité gestion',
    shortName: 'Comptabilité',
    domainId: 'finance',
    description: 'Comptes SYSCOHADA, fiscalité et contrôle de gestion.',
  ),
  Filiere(
    id: 'banque_finance',
    name: 'Banque finance',
    shortName: 'Banque finance',
    domainId: 'finance',
    description: 'Banque, microfinance, marchés et régulation BEAC/COBAC.',
  ),
  Filiere(
    id: 'marketing_commerce',
    name: 'Marketing et commerce international',
    shortName: 'Marketing & commerce',
    domainId: 'commerce',
    description: 'Marchés, distribution, import-export et échanges régionaux.',
  ),
  Filiere(
    id: 'logistique_transport',
    name: 'Logistique transport',
    shortName: 'Logistique & transport',
    domainId: 'commerce',
    description: 'Chaîne logistique, transport et corridors CEMAC.',
  ),
  Filiere(
    id: 'droit_public_prive',
    name: 'Droit (public et privé)',
    shortName: 'Droit',
    domainId: 'droit',
    description: 'Droit OHADA des affaires, droit public et droit privé.',
  ),
  Filiere(
    id: 'lsi_sciences_infirmieres',
    name: 'LSI (sciences infirmières)',
    shortName: 'Sciences infirmières',
    domainId: 'sante',
    description: 'Soins infirmiers, santé publique et prévention.',
  ),
];

Filiere? filiereById(String? id) {
  if (id == null) return null;
  for (final f in filieres) {
    if (f.id == id) return f;
  }
  return null;
}

FiliereDomain domainById(String? id) {
  for (final d in filiereDomains) {
    if (d.id == id) return d;
  }
  return filiereDomains.first;
}

List<Filiere> filieresOfDomain(String domainId) =>
    filieres.where((f) => f.domainId == domainId).toList();

List<String> categoriesForDomain(String? domainId) =>
    domainById(domainId).categories;
