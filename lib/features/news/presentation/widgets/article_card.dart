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

  final months = [
    'jan.', 'fév.', 'mar.', 'avr.', 'mai', 'juin',
    'juil.', 'août', 'sep.', 'oct.', 'nov.', 'déc.',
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
                  padding: const EdgeInsets.fromLTRB(16, 12, 6, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: cat.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            cat.label.toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cat.color,
                              letterSpacing: 1.0,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${article.readingTime} min',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                          if (isRead) ...[
                            const SizedBox(width: 8),
                            Text(
                              '· Lu',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.outline,
                              ),
                            ),
                          ],
                          if (article.importance >= 4) ...[
                            const SizedBox(width: 8),
                            Icon(
                              Icons.circle,
                              size: 6,
                              color: theme.colorScheme.secondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              article.importance >= 5 ? 'Critique' : 'Important',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: VeillooColors.secondaryText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                          const Spacer(),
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

/// Carte « À la une » : le point d'entrée éditorial le plus fort du fil.
class FeaturedArticleCard extends StatelessWidget {
  const FeaturedArticleCard({
    super.key,
    required this.article,
    required this.onTap,
  });

  final Article article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = categoryInfo(article.category);

    return Semantics(
      button: true,
      label: 'À la une. ${cat.label}. ${article.title}',
      child: Material(
        color: VeillooColors.primaryDeep,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: VeillooColors.secondarySoft.withValues(alpha: 0.7),
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'À LA UNE',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: VeillooColors.secondarySoft,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w800,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      cat.label.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: VeillooColors.onPrimary.withValues(alpha: 0.7),
                        letterSpacing: 1.0,
                      ),
                    ),
                    const Spacer(),
                    BookmarkButton(article: article, compact: true),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 10, top: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article.title,
                        maxLines: 4,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: VeillooColors.onPrimary,
                          fontSize: 24,
                          height: 1.18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (article.summary.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          article.summary,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: VeillooColors.onPrimary.withValues(alpha: 0.8),
                            fontSize: 14,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          if (article.isOfficial) ...[
                            const Icon(
                              Icons.verified,
                              size: 14,
                              color: VeillooColors.secondarySoft,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              '${article.sourceName} · ${relativeDate(article.publishedAt)} · ${article.readingTime} min',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color:
                                    VeillooColors.onPrimary.withValues(alpha: 0.65),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward,
                            size: 18,
                            color: VeillooColors.secondarySoft,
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
    );
  }
}
