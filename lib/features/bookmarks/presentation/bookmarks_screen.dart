import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../news/presentation/detail_screen.dart';
import '../../news/presentation/widgets/article_card.dart';
import '../data/bookmarks_repository.dart';

class BookmarksScreen extends StatelessWidget {
  const BookmarksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = BookmarksRepository.instance;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: repo,
          builder: (context, _) {
            final items = repo.items;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Text('Favoris',
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(
                  items.isEmpty
                      ? 'Disponibles hors connexion'
                      : '${items.length} article${items.length > 1 ? 's' : ''} enregistré${items.length > 1 ? 's' : ''} · Hors connexion',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 64),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bookmark_border_rounded,
                            size: 56, color: theme.colorScheme.outlineVariant),
                        const SizedBox(height: 16),
                        Text(
                          'Aucun favori pour le moment.',
                          style: theme.textTheme.titleMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Text(
                            'Appuyez sur le marque-page d\'un article pour le garder ici et le lire hors connexion.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall
                                ?.copyWith(color: theme.colorScheme.outline),
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final a in items)
                  Dismissible(
                    key: Key('bookmark_${a.id}'),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) {
                      HapticFeedback.mediumImpact();
                      repo.toggle(a);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('« ${a.title} » retiré des favoris.'),
                          action: SnackBarAction(
                            label: 'Annuler',
                            onPressed: () => repo.toggle(a),
                          ),
                        ),
                      );
                    },
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.delete_outline,
                          color: theme.colorScheme.onErrorContainer, size: 26),
                    ),
                    child: ArticleCard(
                      article: a,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) => DetailScreen(article: a)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
