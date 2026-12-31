import 'package:flutter/material.dart';

import '../../../core/constants/filieres.dart';
import '../../../core/state/student_controller.dart';
import '../../../core/utils/text_utils.dart';
import '../data/news_repository.dart';
import '../models/article.dart';
import 'detail_screen.dart';
import 'widgets/article_card.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _repo = NewsRepository();
  final _controller = TextEditingController();

  String _query = '';
  String? _category;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _refresh(String domainId) async {
    try {
      await _repo.refresh(domainId, limit: 200);
    } catch (error, stackTrace) {
      debugPrint(
        '[ExploreScreen] Actualisation échouée ($domainId) : $error\n$stackTrace',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hors connexion : affichage du cache.'),
        ),
      );
    }
  }

  List<Article> _filter(List<Article> all, String? activeCategory) {
    final words =
        normalize(_query).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);

    return all.where((a) {
      if (activeCategory != null && a.category != activeCategory) return false;
      if (words.isEmpty) return true;
      final haystack = normalize(
        '${a.title} ${a.summary} ${a.keyPoints.join(' ')} ${a.sourceName}',
      );
      return words.every(haystack.contains);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListenableBuilder(
      listenable: StudentController.instance,
      builder: (context, _) {
        final domainId = StudentController.instance.domainId ?? 'info';
        final domainCategories = categoriesForDomain(domainId);
        final activeCategory = domainCategories.contains(_category)
            ? _category
            : null;

        return Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    onChanged: (v) => setState(() => _query = v),
                    decoration: InputDecoration(
                      hintText: 'Rechercher dans ton domaine…',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Effacer la recherche',
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                _controller.clear();
                                setState(() => _query = '');
                              },
                            ),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: const Text('Tout'),
                          selected: activeCategory == null,
                          onSelected: (_) => setState(() => _category = null),
                        ),
                      ),
                      for (final cat in domainCategories)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(cat),
                            selected: activeCategory == cat,
                            onSelected: (_) => setState(
                              () => _category =
                                  activeCategory == cat ? null : cat,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: StreamBuilder<List<Article>>(
                    stream: _repo.watchByDomain(domainId, limit: 200),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        debugPrint(
                          '[ExploreScreen] Erreur Firestore ($domainId): ${snap.error}\n${snap.stackTrace}',
                        );
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.cloud_off_rounded,
                                  size: 48,
                                  color: theme.colorScheme.error,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'Impossible de charger les articles.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: () => _refresh(domainId),
                                  icon: const Icon(Icons.refresh),
                                  label: const Text('Réessayer'),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      if (!snap.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final results = _filter(snap.data!, activeCategory);
                      if (results.isEmpty) {
                        return RefreshIndicator(
                          onRefresh: () => _refresh(domainId),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 72,
                                ),
                                child: Text(
                                  'Aucun article ne correspond à ta recherche.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: () => _refresh(domainId),
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: results.length,
                          itemBuilder: (_, i) {
                            final a = results[i];
                            return ArticleCard(
                              article: a,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => DetailScreen(article: a),
                                ),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
