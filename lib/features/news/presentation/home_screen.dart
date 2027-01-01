import 'package:flutter/material.dart';

import '../../../../core/constants/categories.dart';
import '../../../../core/constants/filieres.dart';
import '../../../../core/state/student_controller.dart';
import '../../../../core/theme/veilloo_theme.dart';
import '../data/news_repository.dart';
import '../models/article.dart';
import 'detail_screen.dart';
import 'widgets/article_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _repo = NewsRepository();
  String? _selectedCategory;

  static const _africanSources = <String>[
    'ecofin',
    'financial afrik',
    'sika finance',
    'digital business africa',
    'gabonreview',
    'journal du cameroun',
    'rfi afrique',
    'le monde afrique',
  ];

  bool _isAfricanSource(Article article) {
    final name = article.sourceName.toLowerCase();
    return _africanSources.any(name.contains);
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    final prefix = hour >= 18 || hour < 5 ? 'Bonsoir' : 'Bonjour';
    final first = StudentController.instance.firstName;
    return first.isEmpty ? prefix : '$prefix, $first';
  }

  Future<void> _refresh(String domainId) async {
    try {
      await _repo.refresh(domainId);
    } catch (error, stackTrace) {
      debugPrint(
        'Erreur lors de l\'actualisation Firestore ($domainId) : $error\n$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                Icons.wifi_off,
                color: Theme.of(context).colorScheme.onInverseSurface,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text('Hors connexion : affichage du cache.'),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: StudentController.instance,
      builder: (context, _) {
        final student = StudentController.instance;
        final domainId = student.domainId ?? 'info';
        final domain = domainById(domainId);
        final domainCategories = categoriesForDomain(domainId);
        final activeCategory = domainCategories.contains(_selectedCategory)
            ? _selectedCategory
            : null;

        return Scaffold(
          body: SafeArea(
            child: StreamBuilder<List<Article>>(
              stream: _repo.watchByDomain(domainId),
              builder: (context, snap) {
                if (snap.hasError) {
                  debugPrint(
                    'Erreur flux Firestore ($domainId) : ${snap.error}\n${snap.stackTrace}',
                  );
                  return _ErrorState(onRetry: () => _refresh(domainId));
                }
                if (!snap.hasData) {
                  return const _SkeletonList();
                }

                final all = snap.data!;
                final filtered = activeCategory == null
                    ? all
                    : all.where((a) => a.category == activeCategory).toList();
                final featured = filtered.isEmpty
                    ? null
                    : filtered.firstWhere(
                        _isAfricanSource,
                        orElse: () => filtered.first,
                      );
                final rest = featured == null
                    ? const <Article>[]
                    : filtered.where((a) => a.id != featured.id).toList();

                return RefreshIndicator(
                  onRefresh: () => _refresh(domainId),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: [
                      // --- En-tête : salutation + domaine ---
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _greeting(),
                                  style: theme.textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Icon(
                                      domain.icon,
                                      size: 16,
                                      color: VeillooColors.orangeText(theme.brightness),
                                    ),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${domain.name} · ${student.filiere?.shortName ?? ''}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.labelLarge
                                            ?.copyWith(
                                          color: VeillooColors.orangeText(theme.brightness),
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // --- Catégories du domaine + "Tout" ---
                      SizedBox(
                        height: 48,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('Tout'),
                                selected: activeCategory == null,
                                onSelected: (_) =>
                                    setState(() => _selectedCategory = null),
                              ),
                            ),
                            for (final cat in domainCategories)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(cat),
                                  selected: activeCategory == cat,
                                  onSelected: (_) => setState(
                                    () => _selectedCategory =
                                        activeCategory == cat ? null : cat,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      if (filtered.isEmpty)
                        const _EmptyState()
                      else ...[
                        // --- Article à la une ---
                        if (featured != null) ...[
                          _FeaturedArticleCard(
                            article: featured,
                            domain: domain,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DetailScreen(article: featured),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // --- Liste ---
                        for (final a in rest)
                          ArticleCard(
                            article: a,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => DetailScreen(article: a),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _FeaturedArticleCard extends StatelessWidget {
  const _FeaturedArticleCard({
    required this.article,
    required this.domain,
    required this.onTap,
  });

  final Article article;
  final FiliereDomain domain;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = categoryInfo(article.category);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ArticleBanner(imageUrl: article.imageUrl, domain: domain),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'À LA UNE · ${cat.label.toUpperCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.brightness == Brightness.dark
                                  ? theme.colorScheme.primary
                                  : VeillooColors.primary,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${article.readingTime} min',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    article.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  if (article.summary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      article.summary,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    '${article.sourceName} · ${relativeDate(article.publishedAt)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArticleBanner extends StatelessWidget {
  const _ArticleBanner({required this.imageUrl, required this.domain});

  final String? imageUrl;
  final FiliereDomain domain;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      height: 80,
      width: double.infinity,
      color: VeillooColors.primary.withValues(alpha: 0.08),
      child: Center(
        child: Icon(
          domain.icon,
          size: 32,
          color: VeillooColors.primary.withValues(alpha: 0.65),
        ),
      ),
    );

    if (imageUrl == null || imageUrl!.isEmpty) {
      return fallback;
    }

    return SizedBox(
      height: 160,
      width: double.infinity,
      child: Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Column(
        children: [
          Icon(
            Icons.article_outlined,
            size: 52,
            color: theme.colorScheme.outlineVariant,
          ),
          const SizedBox(height: 14),
          Text(
            'Aucun article disponible pour le moment.',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Tire vers le bas pour actualiser ou change de catégorie.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded,
                size: 52, color: theme.colorScheme.error),
            const SizedBox(height: 14),
            Text(
              'Impossible de charger les actualités.',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 4,
      itemBuilder: (_, index) => Container(
        height: index == 0 ? 220 : 120,
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
