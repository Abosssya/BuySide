import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/news_article.dart';
import '../providers/journal.dart';
import '../providers/news.dart';
import '../widgets/hero.dart';
import '../widgets/news_card.dart';

class MarketFeedScreen extends StatefulWidget {
  const MarketFeedScreen({super.key});

  @override
  State<MarketFeedScreen> createState() => _MarketFeedScreenState();
}

class _MarketFeedScreenState extends State<MarketFeedScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final news = context.read<NewsProvider>();
      if (news.articles.isEmpty && !news.isLoading) {
        news.fetchNews();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openArticle(NewsArticle article, String heroTag) {
    Navigator.pushNamed(
      context,
      '/detail',
      arguments: {
        'article': article,
        'heroTag': heroTag,
      },
    );
  }

  String _capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    final news = context.watch<NewsProvider>();
    final journalCount = context.watch<JournalProvider>().count;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Buyside',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3),
        ),
        actions: [
          IconButton(
            tooltip: 'Scenario Valuation',
            onPressed: () => Navigator.pushNamed(context, '/valuation'),
            icon: const Icon(Icons.candlestick_chart_outlined),
          ),
          IconButton(
            tooltip: 'Research Journal',
            onPressed: () => Navigator.pushNamed(context, '/journal'),
            icon: Badge(
              isLabelVisible: journalCount > 0,
              label: Text('$journalCount'),
              child: const Icon(Icons.bookmark_outline_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Settings & Vault',
            onPressed: () => Navigator.pushNamed(context, '/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 6),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                context.read<NewsProvider>().updateSearchQuery(value);
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: 'Search headlines, sources, tickers...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  tooltip: 'Clear search',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () {
                    _searchController.clear();
                    context.read<NewsProvider>().clearSearch();
                    setState(() {});
                  },
                )
                    : null,
                isDense: true,
                filled: true,
                fillColor: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              itemCount: NewsProvider.categories.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final category = NewsProvider.categories[index];
                final isSelected = news.selectedCategory == category;
                return ChoiceChip(
                  label: Text(_capitalize(category)),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected && !isSelected) {
                      context.read<NewsProvider>().fetchNews(category: category);
                    }
                  },
                );
              },
            ),
          ),
          if (news.isShowingCachedData)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 6, 14, 2),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.cloud_off_rounded,
                    size: 16,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Offline cache loaded. Pull down to refresh when online.',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: scheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: _buildFeedBody(context, news),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedBody(BuildContext context, NewsProvider news) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    if (news.isLoading && news.articles.isEmpty) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Loading live market feed...'),
          ],
        ),
      );
    }

    if (news.errorMessage != null && news.articles.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                news.hasApiKey
                    ? Icons.wifi_off_rounded
                    : Icons.vpn_key_outlined,
                size: 48,
                color: scheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                news.errorMessage!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  if (!news.hasApiKey)
                    FilledButton.icon(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/settings'),
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Open Settings'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => context
                        .read<NewsProvider>()
                        .fetchNews(forceRefresh: true),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    final filtered = news.filteredArticles;
    final showCarousel =
        news.searchQuery.trim().isEmpty && news.topStories.isNotEmpty;

    return RefreshIndicator(
      onRefresh: () =>
          context.read<NewsProvider>().fetchNews(forceRefresh: true),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(top: 8, bottom: 20),
        itemCount: filtered.isEmpty ? 2 : filtered.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showCarousel) ...[
                  HeroCarousel(
                    articles: news.topStories,
                    onArticleTap: _openArticle,
                  ),
                  const SizedBox(height: 14),
                ],
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Row(
                    children: [
                      Text(
                        news.searchQuery.trim().isEmpty
                            ? 'Latest ${_capitalize(news.selectedCategory)} News'
                            : 'Search Results',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${filtered.length} stories',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          if (filtered.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Center(
                child: Text(
                  'No stories match "${news.searchQuery}".',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            );
          }

          final article = filtered[index - 1];
          return NewsCard(
            article: article,
            onTap: () => _openArticle(article, article.heroTag),
          );
        },
      ),
    );
  }
}