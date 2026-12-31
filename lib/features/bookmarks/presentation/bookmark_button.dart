import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../news/models/article.dart';
import '../data/bookmarks_repository.dart';

class BookmarkButton extends StatelessWidget {
  const BookmarkButton({super.key, required this.article, this.compact = false});

  final Article article;
  final bool compact; // version réduite pour les cartes

  @override
  Widget build(BuildContext context) {
    final repo = BookmarksRepository.instance;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final saved = repo.isBookmarked(article.id);
        return IconButton(
          // Zone de tap minimale 48×48dp (Android) / 44pt (iOS),
          // même en mode compact où l'icône est visuellement plus petite.
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          visualDensity: compact ? VisualDensity.compact : null,
          iconSize: compact ? 22 : 24,
          tooltip: saved ? 'Retirer des favoris' : 'Ajouter aux favoris',
          icon: Icon(saved ? Icons.bookmark : Icons.bookmark_border),
          color: saved ? Theme.of(context).colorScheme.primary : null,
          onPressed: () {
            HapticFeedback.lightImpact();
            repo.toggle(article);
          },
        );
      },
    );
  }
}
