class Article {
  final String id;
  final String domain;
  final String title;
  final String category;
  final String summary;
  final List<String> keyPoints;
  final String impact;
  final String sourceName;
  final String sourceUrl;
  final String sourceTier; // "official" | "press"
  final DateTime publishedAt;
  final DateTime generatedAt;
  final int readingTime;
  final int importance;
  final String? imageUrl;

  const Article({
    required this.id,
    required this.domain,
    required this.title,
    required this.category,
    required this.summary,
    required this.keyPoints,
    required this.impact,
    required this.sourceName,
    required this.sourceUrl,
    required this.sourceTier,
    required this.publishedAt,
    required this.generatedAt,
    required this.readingTime,
    required this.importance,
    this.imageUrl,
  });

  bool get isOfficial => sourceTier == 'official';

  factory Article.fromMap(String id, Map<String, dynamic> m) {
    DateTime date(dynamic v) =>
        DateTime.tryParse(v?.toString() ?? '')?.toLocal() ?? DateTime.now();

    return Article(
      id: id,
      domain: m['domain'] as String? ?? 'info',
      title: m['title'] as String? ?? '',
      category: m['category'] as String? ?? '',
      summary: m['summary'] as String? ?? '',
      keyPoints: List<String>.from(m['key_points'] ?? const []),
      impact: m['impact'] as String? ?? '',
      sourceName: m['source_name'] as String? ?? '',
      sourceUrl: m['source_url'] as String? ?? '',
      sourceTier: m['source_tier'] as String? ?? 'press',
      publishedAt: date(m['published_at']),
      generatedAt: date(m['generated_at']),
      readingTime: (m['reading_time'] as num?)?.toInt() ?? 1,
      importance: (m['importance'] as num?)?.toInt() ?? 3,
      imageUrl: m['image_url'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'domain': domain,
        'title': title,
        'category': category,
        'summary': summary,
        'key_points': keyPoints,
        'impact': impact,
        'source_name': sourceName,
        'source_url': sourceUrl,
        'source_tier': sourceTier,
        'published_at': publishedAt.toUtc().toIso8601String(),
        'generated_at': generatedAt.toUtc().toIso8601String(),
        'reading_time': readingTime,
        'importance': importance,
        if (imageUrl != null) 'image_url': imageUrl,
      };
}
