import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/news_article.dart';
import '../models/research_memo.dart';
import '../models/stock_quote.dart';
import '../providers/journal.dart';
import '../providers/news.dart';

class ArticleDetailScreen extends StatefulWidget {
  final NewsArticle article;
  final String heroTag;

  const ArticleDetailScreen({
    super.key,
    required this.article,
    required this.heroTag,
  });

  @override
  State<ArticleDetailScreen> createState() => _ArticleDetailScreenState();
}

class _ArticleDetailScreenState extends State<ArticleDetailScreen> {
  final _formKey = GlobalKey<FormState>();

  final _tickerController = TextEditingController();
  final _currentPriceController = TextEditingController();
  final _bearPriceController = TextEditingController();
  final _basePriceController = TextEditingController();
  final _bullPriceController = TextEditingController();
  final _bearProbController = TextEditingController(text: '25');
  final _baseProbController = TextEditingController(text: '50');
  final _bullProbController = TextEditingController(text: '25');
  final _thesisController = TextEditingController();

  StockQuote? _quote;
  bool _isFetchingQuote = false;
  String? _quoteError;
  bool _isSaving = false;

  @override
  void dispose() {
    _tickerController.dispose();
    _currentPriceController.dispose();
    _bearPriceController.dispose();
    _basePriceController.dispose();
    _bullPriceController.dispose();
    _bearProbController.dispose();
    _baseProbController.dispose();
    _bullProbController.dispose();
    _thesisController.dispose();
    super.dispose();
  }

  Future<void> _lookupQuote() async {
    final symbol = _tickerController.text.trim().toUpperCase();
    if (symbol.isEmpty) {
      setState(() => _quoteError = 'Enter a ticker symbol (e.g. AAPL, NVDA).');
      return;
    }

    final news = context.read<NewsProvider>();
    if (!news.hasApiKey) {
      setState(
            () => _quoteError =
        'Add your Finnhub API key in Settings to fetch live quotes.',
      );
      return;
    }

    setState(() {
      _isFetchingQuote = true;
      _quoteError = null;
    });

    final quote = await news.fetchQuote(symbol);
    if (!mounted) return;

    if (quote == null) {
      setState(() {
        _isFetchingQuote = false;
        _quote = null;
        _quoteError = 'Ticker "$symbol" not found or API limit reached.';
      });
      return;
    }

    setState(() {
      _isFetchingQuote = false;
      _quote = quote;
      _tickerController.text = quote.symbol;
      _currentPriceController.text = quote.currentPrice.toStringAsFixed(2);
      _bearPriceController.text = (quote.currentPrice * 0.85).toStringAsFixed(2);
      _basePriceController.text = (quote.currentPrice * 1.10).toStringAsFixed(2);
      _bullPriceController.text = (quote.currentPrice * 1.30).toStringAsFixed(2);
    });
  }

  double? _parseDouble(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '.'));
  }

  ResearchMemo? _buildPreviewMemo() {
    final current = _parseDouble(_currentPriceController);
    final bear = _parseDouble(_bearPriceController);
    final base = _parseDouble(_basePriceController);
    final bull = _parseDouble(_bullPriceController);
    final bearProb = _parseDouble(_bearProbController) ?? 0.0;
    final baseProb = _parseDouble(_baseProbController) ?? 0.0;
    final bullProb = _parseDouble(_bullProbController) ?? 0.0;

    if (current == null ||
        current <= 0 ||
        bear == null ||
        base == null ||
        bull == null ||
        (bearProb + baseProb + bullProb) <= 0) {
      return null;
    }

    final ticker = _tickerController.text.trim().toUpperCase();
    return ResearchMemo(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      ticker: ticker.isEmpty ? 'N/A' : ticker,
      articleHeadline: widget.article.headline,
      articleId: widget.article.id,
      currentPrice: current,
      bearPrice: bear,
      basePrice: base,
      bullPrice: bull,
      bearProb: bearProb,
      baseProb: baseProb,
      bullProb: bullProb,
      thesisNote: _thesisController.text.trim(),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> _saveMemo() async {
    if (!_formKey.currentState!.validate()) return;

    final memo = _buildPreviewMemo();
    if (memo == null) return;

    setState(() => _isSaving = true);
    await context.read<JournalProvider>().addMemo(memo);
    if (!mounted) return;

    setState(() => _isSaving = false);
    _thesisController.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${memo.ticker} valuation memo to Journal.'),
        action: SnackBarAction(
          label: 'View Journal',
          onPressed: () => Navigator.pushNamed(context, '/journal'),
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day • $hour:$minute';
  }

  Color _stanceColor(String stance) {
    switch (stance) {
      case 'STRONG BUY':
        return Colors.green.shade700;
      case 'OVERWEIGHT':
        return Colors.teal.shade600;
      case 'HOLD':
        return Colors.amber.shade800;
      default:
        return Colors.red.shade700;
    }
  }

  String? _validatePositiveNumber(String? value, String label) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) {
      return 'Enter valid $label';
    }
    return null;
  }

  String? _validateNonNegative(String? value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0) {
      return 'Invalid';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final preview = _buildPreviewMemo();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Article & Valuation'),
        actions: [
          IconButton(
            tooltip: 'Research Journal',
            onPressed: () => Navigator.pushNamed(context, '/journal'),
            icon: const Icon(Icons.bookmark_outline_rounded),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Hero(
              tag: widget.heroTag,
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: widget.article.image.startsWith('http')
                    ? Image.network(
                  widget.article.image,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      _imagePlaceholder(scheme),
                )
                    : _imagePlaceholder(scheme),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.article.source,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _formatDateTime(widget.article.publishedAt),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.article.headline,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.article.summary.isNotEmpty
                        ? widget.article.summary
                        : 'No summary provided by the publisher for this story.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 28, indent: 16, endIndent: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live Quote & Scenario Valuation',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Fetch a live Finnhub quote or enter prices manually to model expected return.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _tickerController,
                            textCapitalization: TextCapitalization.characters,
                            textInputAction: TextInputAction.search,
                            onFieldSubmitted: (_) => _lookupQuote(),
                            onChanged: (_) => setState(() {}),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter ticker';
                              }
                              return null;
                            },
                            decoration: InputDecoration(
                              labelText: 'Ticker',
                              hintText: 'AAPL',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: _isFetchingQuote ? null : _lookupQuote,
                            icon: _isFetchingQuote
                                ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                                : const Icon(Icons.search_rounded, size: 18),
                            label: const Text('Quote'),
                          ),
                        ),
                      ],
                    ),
                    if (_quoteError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _quoteError!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.error,
                        ),
                      ),
                    ],
                    if (_quote != null) ...[
                      const SizedBox(height: 12),
                      _buildQuoteCard(context, _quote!),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _currentPriceController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(() {}),
                      validator: (v) => _validatePositiveNumber(v, 'price'),
                      decoration: InputDecoration(
                        labelText: 'Current / Entry Price (\$)',
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _bearPriceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (v) => _validatePositiveNumber(v, 'bear'),
                            decoration: InputDecoration(
                              labelText: 'Bear (\$)',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _basePriceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (v) => _validatePositiveNumber(v, 'base'),
                            decoration: InputDecoration(
                              labelText: 'Base (\$)',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _bullPriceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: (v) => _validatePositiveNumber(v, 'bull'),
                            decoration: InputDecoration(
                              labelText: 'Bull (\$)',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _bearProbController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: _validateNonNegative,
                            decoration: InputDecoration(
                              labelText: 'Bear %',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _baseProbController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: _validateNonNegative,
                            decoration: InputDecoration(
                              labelText: 'Base %',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextFormField(
                            controller: _bullProbController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            onChanged: (_) => setState(() {}),
                            validator: _validateNonNegative,
                            decoration: InputDecoration(
                              labelText: 'Bull %',
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (preview != null) ...[
                      const SizedBox(height: 14),
                      _buildValuationPreview(context, preview),
                    ],
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _thesisController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Investment Thesis Note (optional)',
                        hintText:
                        'Key catalysts, margin assumptions, or risks...',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: _isSaving ? null : _saveMemo,
                        icon: _isSaving
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(Icons.bookmark_add_outlined),
                        label: const Text('Save to Research Journal'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteCard(BuildContext context, StockQuote quote) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final changeColor =
    quote.isPositive ? Colors.green.shade600 : Colors.red.shade600;
    final sign = quote.isPositive ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                quote.symbol,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '\$${quote.currentPrice.toStringAsFixed(2)}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                '$sign${quote.change.toStringAsFixed(2)} ($sign${quote.percentChange.toStringAsFixed(2)}%)',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: changeColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Open: \$${quote.openPrice.toStringAsFixed(2)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                'H: \$${quote.highPrice.toStringAsFixed(2)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                'L: \$${quote.lowPrice.toStringAsFixed(2)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                'Prev: \$${quote.previousClose.toStringAsFixed(2)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildValuationPreview(BuildContext context, ResearchMemo preview) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stanceColor = _stanceColor(preview.stanceLabel);
    final returnColor =
    preview.isBullish ? Colors.green.shade600 : Colors.red.shade600;
    final sign = preview.isBullish ? '+' : '';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: stanceColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: stanceColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Probability-Weighted Target E[P]',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '\$${preview.expectedPrice.toStringAsFixed(2)}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: stanceColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  preview.stanceLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: stanceColor,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$sign${preview.expectedReturnPct.toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: returnColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder(ColorScheme scheme) {
    return Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.candlestick_chart_rounded,
        size: 52,
        color: scheme.onSurfaceVariant.withValues(alpha: 0.45),
      ),
    );
  }
}