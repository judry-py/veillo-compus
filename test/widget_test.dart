// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veilloo/features/news/models/article.dart';
import 'package:veilloo/features/news/presentation/widgets/article_card.dart';

void main() {
  test('Article.fromMap applies defaults and parses values', () {
    final article = Article.fromMap('article-1', {
      'title': 'Flutter release',
      'importance': 5,
      'published_at': '2026-10-02T08:00:00Z',
    });

    expect(article.id, 'article-1');
    expect(article.title, 'Flutter release');
    expect(article.category, 'general');
    expect(article.importance, 5);
    expect(article.publishedAt.toUtc(), DateTime.utc(2026, 10, 2, 8));
  });

  testWidgets('ArticleCard keeps its intrinsic height inside a list', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final article = Article.fromMap('article-1', {
      'title': 'Flutter release',
      'summary': 'A concise summary of the release.',
      'source_name': 'Flutter',
      'published_at': DateTime(2026, 10, 2).toIso8601String(),
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              ArticleCard(article: article, onTap: () {}),
              ArticleCard(article: article, onTap: () {}),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    final cardSizes = find.byType(ArticleCard).evaluate().map((element) {
      return tester.getSize(find.byWidget(element.widget));
    }).toList();
    expect(cardSizes, hasLength(2));
    for (final size in cardSizes) {
      expect(size.height, lessThan(400));
    }
  });
}
