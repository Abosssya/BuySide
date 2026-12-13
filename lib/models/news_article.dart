class NewsArticle {
  final int id;
  final String category;
  final int datetime;
  final String headline;
  final String image;
  final String related;
  final String source;
  final String summary;
  final String url;

  const NewsArticle({
    required this.id,
    required this.category,
    required this.datetime,
    required this.headline,
    required this.image,
    required this.related,
    required this.source,
    required this.summary,
    required this.url,
  });

  String get heroTag => 'article_hero_$id';

  DateTime get publishedAt =>
      DateTime.fromMillisecondsSinceEpoch(datetime * 1000);
  String get suggestedTicker {
    final cleanedRelated = related.split(',').first.trim().toUpperCase();
    if (RegExp(r'^[A-Z]{1,5}$').hasMatch(cleanedRelated)) {
      return cleanedRelated;
    }

    final upperHeadline = headline.toUpperCase();
    const keywordMap = <String, String>{
      'APPLE': 'AAPL',
      'NVIDIA': 'NVDA',
      'MICROSOFT': 'MSFT',
      'TESLA': 'TSLA',
      'AMAZON': 'AMZN',
      'GOOGLE': 'GOOGL',
      'ALPHABET': 'GOOGL',
      'META': 'META',
      'JPMORGAN': 'JPM',
      'GOLDMAN': 'GS',
      'NETFLIX': 'NFLX',
      'AMD': 'AMD',
      'INTEL': 'INTC',
      'OIL': 'XOM',
      'BITCOIN': 'COIN',
      'CRYPTO': 'COIN',
    };

    for (final entry in keywordMap.entries) {
      if (upperHeadline.contains(entry.key)) return entry.value;
    }
    return 'SPY';
  }

  factory NewsArticle.fromJson(Map<String, dynamic> json) {
    final rawHeadline = (json['headline'] as String?)?.trim();
    final rawSummary = (json['summary'] as String?)?.trim();
    final rawSource = (json['source'] as String?)?.trim();

    return NewsArticle(
      id: (json['id'] as num?)?.toInt() ?? 0,
      category: (json['category'] as String?)?.trim().isNotEmpty == true
          ? (json['category'] as String).trim()
          : 'general',
      datetime: (json['datetime'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch ~/ 1000,
      headline: (rawHeadline != null && rawHeadline.isNotEmpty)
          ? rawHeadline
          : 'Untitled Market Brief',
      image: (json['image'] as String?)?.trim() ?? '',
      related: (json['related'] as String?)?.trim() ?? '',
      source: (rawSource != null && rawSource.isNotEmpty)
          ? rawSource
          : 'Market Wire',
      summary: (rawSummary != null && rawSummary.isNotEmpty)
          ? rawSummary
          : 'No executive summary provided for this brief.',
      url: (json['url'] as String?)?.trim() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'datetime': datetime,
      'headline': headline,
      'image': image,
      'related': related,
      'source': source,
      'summary': summary,
      'url': url,
    };
  }
}