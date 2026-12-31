import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veilloo/core/constants/categories.dart';
import 'package:veilloo/core/constants/filieres.dart';
import 'package:veilloo/core/utils/text_utils.dart';
import 'package:veilloo/features/news/models/article.dart';
import 'package:veilloo/features/news/presentation/widgets/article_card.dart';

void main() {
  test('Article.fromMap applies defaults and parses values', () {
    final article = Article.fromMap('article-1', {
      'domain': 'info',
      'category': 'IA',
      'title': 'Nouveauté IA',
      'importance': 5,
      'published_at': '2026-10-02T08:00:00Z',
    });

    expect(article.id, 'article-1');
    expect(article.domain, 'info');
    expect(article.category, 'IA');
    expect(article.title, 'Nouveauté IA');
    expect(article.importance, 5);
    expect(article.publishedAt.toUtc(), DateTime.utc(2026, 10, 2, 8));
  });

  test('Filières and domains constants are consistent (6 domains, 10 filières)', () {
    expect(filiereDomains, hasLength(6));
    expect(filieres, hasLength(10));

    final domainIds = filiereDomains.map((d) => d.id).toSet();
    for (final f in filieres) {
      expect(domainIds.contains(f.domainId), isTrue);
    }
    for (final d in filiereDomains) {
      expect(d.categories, hasLength(3));
      for (final c in d.categories) {
        expect(categories.containsKey(c), isTrue);
      }
    }
  });

  test('normalize strips accents and case for local search', () {
    expect(normalize('Sécurité Réseau OHADA'), 'securite reseau ohada');
    expect(normalize('Santé Publique & Cœur'), 'sante publique & coeur');
  });

  testWidgets(
    'ArticleCard renders without overflow on narrow screens and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final article = Article.fromMap('article-1', {
        'domain': 'sante',
        'category': 'Santé publique',
        'title':
            'Campagne nationale de prévention et de soins en santé publique',
        'summary': 'Un résumé concis de la campagne régionale.',
        'source_name': 'Inserm (actualités)',
        'source_tier': 'official',
        'importance': 5,
        'reading_time': 4,
        'published_at': DateTime(2026, 10, 2).toIso8601String(),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
            child: Scaffold(
              body: ListView(
                children: [
                  ArticleCard(article: article, onTap: () {}),
                  ArticleCard(article: article, onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final cardSizes = find.byType(ArticleCard).evaluate().map((element) {
        return tester.getSize(find.byWidget(element.widget));
      }).toList();
      expect(cardSizes, hasLength(2));
    },
  );
}
