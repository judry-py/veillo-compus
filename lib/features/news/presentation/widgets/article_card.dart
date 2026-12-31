import 'package:flutter/material.dart';

import '../../../../core/constants/categories.dart';
import '../../../../core/theme/veilloo_theme.dart';
import '../../../../core/utils/read_status.dart';
import '../../../bookmarks/presentation/bookmark_button.dart';
import '../../models/article.dart';

/// Retourne une chaîne lisible relative à maintenant, sans package externe.
String relativeDate(DateTime dt) {
  final now = DateTime.now();
  final diff = now.difference(dt);

  if (diff.inSeconds < 60) return 'À l\'instant';
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'Hier';

  const months = [
    'jan.',
    'fév.',
    'mar.',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sep.',
    'oct.',
    'nov.',
    'déc.',
  ];
  final day = dt.day;
  final month = months[dt.month - 1];
  if (dt.year == now.year) return '$day $month';
  return '$day $month ${dt.year}';
}

class ArticleCard extends StatelessWidget {
  const ArticleCard({super.key, required this.article, required this.onTap});

  final Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = categoryInfo(article.category);
    final catColor = cat.colorFor(theme.brightness);
    final orangeText = VeillooColors.orangeText(theme.brightness);

    return ListenableBuilder(
      listenable: ReadStatus.instance,
      builder: (context, _) {
        final isRead = ReadStatus.instance.isRead(article.id);
        final importanceLabel = article.importance >= 5
            ? 'Article critique'
            : article.importance >= 4
                ? 'Article important'
                : null;

        return Semantics(
          button: true,
          label: [
            if (importanceLabel != null) importanceLabel,
            if (isRead) 'Lu',
            cat.label,
            article.title,
            '${article.readingTime} minutes de lecture',
            article.sourceName,
          ].join('. '),
          child: Opacity(
            opacity: isRead ? 0.68 : 1.0,
            child: Card(
              key: ValueKey(article.id),
              margin: const EdgeInsets.only(bottom: 12),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 6, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: catColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Text(
                                  cat.label.toUpperCase(),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: catColor,
                                    letterSpacing: 1.0,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${article.readingTime} min',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                                if (isRead)
                                  Text(
                                    '· Lu',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.outline,
                                    ),
                                  ),
                                if (article.importance >= 4) ...[
                                  Icon(
                                    Icons.circle,
                                    size: 6,
                                    color: VeillooColors.secondary,
                                  ),
                                  Text(
                                    article.importance >= 5
                                        ? 'Critique'
                                        : 'Important',
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: orangeText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          BookmarkButton(article: article, compact: true),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              article.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 18,
                                height: 1.25,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            if (article.summary.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                article.summary,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (article.isOfficial) ...[
                                  Icon(
                                    Icons.verified,
                                    size: 14,
                                    color: theme.colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Expanded(
                                  child: Text(
                                    '${article.sourceName} · ${relativeDate(article.publishedAt)}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: theme.colorScheme.outline,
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
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
