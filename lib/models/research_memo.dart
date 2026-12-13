class ResearchMemo {
  final String id;
  final String ticker;
  final String articleHeadline;
  final int? articleId;
  final double currentPrice;
  final double bearPrice;
  final double basePrice;
  final double bullPrice;
  final double bearProb;
  final double baseProb;
  final double bullProb;
  final String thesisNote;
  final int createdAtMs;

  const ResearchMemo({
    required this.id,
    required this.ticker,
    required this.articleHeadline,
    this.articleId,
    required this.currentPrice,
    required this.bearPrice,
    required this.basePrice,
    required this.bullPrice,
    required this.bearProb,
    required this.baseProb,
    required this.bullProb,
    required this.thesisNote,
    required this.createdAtMs,
  });

  DateTime get createdAt => DateTime.fromMillisecondsSinceEpoch(createdAtMs);

  double get expectedPrice {
    final totalProb = bearProb + baseProb + bullProb;
    if (totalProb <= 0) return basePrice;
    return (bearPrice * bearProb +
        basePrice * baseProb +
        bullPrice * bullProb) /
        totalProb;
  }

  double get expectedReturnPct {
    if (currentPrice <= 0) return 0.0;
    return ((expectedPrice - currentPrice) / currentPrice) * 100.0;
  }

  bool get isBullish => expectedReturnPct >= 0;

  String get stanceLabel {
    if (expectedReturnPct >= 15.0) return 'STRONG BUY';
    if (expectedReturnPct >= 5.0) return 'OVERWEIGHT';
    if (expectedReturnPct > -5.0) return 'HOLD';
    return 'UNDERWEIGHT';
  }

  factory ResearchMemo.fromJson(Map<String, dynamic> json) {
    return ResearchMemo(
      id: (json['id'] as String?) ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      ticker: (json['ticker'] as String?)?.toUpperCase() ?? 'N/A',
      articleHeadline:
      (json['articleHeadline'] as String?) ?? 'Standalone Valuation Memo',
      articleId: (json['articleId'] as num?)?.toInt(),
      currentPrice: (json['currentPrice'] as num?)?.toDouble() ?? 0.0,
      bearPrice: (json['bearPrice'] as num?)?.toDouble() ?? 0.0,
      basePrice: (json['basePrice'] as num?)?.toDouble() ?? 0.0,
      bullPrice: (json['bullPrice'] as num?)?.toDouble() ?? 0.0,
      bearProb: (json['bearProb'] as num?)?.toDouble() ?? 25.0,
      baseProb: (json['baseProb'] as num?)?.toDouble() ?? 50.0,
      bullProb: (json['bullProb'] as num?)?.toDouble() ?? 25.0,
      thesisNote: (json['thesisNote'] as String?) ?? '',
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticker': ticker,
      'articleHeadline': articleHeadline,
      'articleId': articleId,
      'currentPrice': currentPrice,
      'bearPrice': bearPrice,
      'basePrice': basePrice,
      'bullPrice': bullPrice,
      'bearProb': bearProb,
      'baseProb': baseProb,
      'bullProb': bullProb,
      'thesisNote': thesisNote,
      'createdAtMs': createdAtMs,
    };
  }
}