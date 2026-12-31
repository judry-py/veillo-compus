import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/categories.dart';
import '../../../core/constants/filieres.dart';
import '../../../core/theme/veilloo_theme.dart';
import '../../../core/utils/read_status.dart';
import '../../bookmarks/presentation/bookmark_button.dart';
import '../models/article.dart';
import 'widgets/article_card.dart';

class DetailScreen extends StatefulWidget {
  const DetailScreen({super.key, required this.article});

  final Article article;

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  @override
  void initState() {
    super.initState();
    ReadStatus.instance.markRead(widget.article.id);
  }

  Future<void> _openSource() async {
    final uri = Uri.tryParse(widget.article.sourceUrl);
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
      if (!opened) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[DetailScreen] Ouverture source échouée : $e');
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (e2) {
        debugPrint('[DetailScreen] Repli navigateur externe échoué : $e2');
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Impossible d\'ouvrir le lien de la source.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = categoryInfo(widget.article.category);
    final domain = domainById(widget.article.domain);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          cat.label.toUpperCase(),
          style: theme.textTheme.labelLarge?.copyWith(
            color: cat.colorFor(theme.brightness),
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
          ),
        ),
        actions: [
          BookmarkButton(article: widget.article),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Partager',
            onPressed: () => Share.share(
              '${widget.article.title}\n${widget.article.sourceUrl}',
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (widget.article.imageUrl != null &&
              widget.article.imageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 180,
                width: double.infinity,
                child: Image.network(
                  widget.article.imageUrl!,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    height: 120,
                    color: VeillooColors.primary.withValues(alpha: 0.08),
                    child: Center(
                      child: Icon(domain.icon,
                          size: 40, color: VeillooColors.primary),
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 12),
          Text(
            widget.article.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                widget.article.sourceName,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (widget.article.isOfficial)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: VeillooColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Source officielle',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              Text(
                '· ${widget.article.readingTime} min · ${relativeDate(widget.article.publishedAt)}',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Résumé IA
          Text(
            'Résumé',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.article.summary,
            style: theme.textTheme.bodyLarge?.copyWith(height: 1.55),
          ),

          // Points clés
          if (widget.article.keyPoints.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Points clés',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            for (final point in widget.article.keyPoints)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 7, right: 10),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: VeillooColors.secondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        point,
                        style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
          ],

          // Impact pour l'étudiant
          if (widget.article.impact.isNotEmpty) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: VeillooColors.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: VeillooColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Impact pour toi',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.article.impact,
                    style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),
          Text(
            'Le résumé peut contenir des erreurs. Consulte la source originale pour vérification.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _openSource,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Lire la source'),
          ),
        ],
      ),
    );
  }
}
