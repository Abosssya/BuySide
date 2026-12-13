class StockQuote {
  final String symbol;
  final double currentPrice;
  final double change;
  final double percentChange;
  final double highPrice;
  final double lowPrice;
  final double openPrice;
  final double previousClose;
  final int timestamp;

  const StockQuote({
    required this.symbol,
    required this.currentPrice,
    required this.change,
    required this.percentChange,
    required this.highPrice,
    required this.lowPrice,
    required this.openPrice,
    required this.previousClose,
    required this.timestamp,
  });

  bool get isValid => currentPrice > 0;

  bool get isPositive => change >= 0;

  factory StockQuote.fromJson(String symbol, Map<String, dynamic> json) {
    return StockQuote(
      symbol: symbol.trim().toUpperCase(),
      currentPrice: (json['c'] as num?)?.toDouble() ?? 0.0,
      change: (json['d'] as num?)?.toDouble() ?? 0.0,
      percentChange: (json['dp'] as num?)?.toDouble() ?? 0.0,
      highPrice: (json['h'] as num?)?.toDouble() ?? 0.0,
      lowPrice: (json['l'] as num?)?.toDouble() ?? 0.0,
      openPrice: (json['o'] as num?)?.toDouble() ?? 0.0,
      previousClose: (json['pc'] as num?)?.toDouble() ?? 0.0,
      timestamp: (json['t'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'c': currentPrice,
      'd': change,
      'dp': percentChange,
      'h': highPrice,
      'l': lowPrice,
      'o': openPrice,
      'pc': previousClose,
      't': timestamp,
    };
  }
}