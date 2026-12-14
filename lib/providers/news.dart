import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/news_article.dart';
import '../models/stock_quote.dart';

class NewsProvider extends ChangeNotifier {
  static const String _baseUrl = 'https://finnhub.io/api/v1';
  static const String _categoryKey = 'default_news_category';
  static const String _cachePrefix = 'cached_news_';
  static const String _apiKeyVaultKey = 'finnhub_api_key';
  static const String _strategyNoteVaultKey = 'private_strategy_note';

  static const List<String> categories = [
    'general',
    'forex',
    'crypto',
    'merger',
  ];

  final SharedPreferences _prefs;
  final FlutterSecureStorage _secureStorage;

  List<NewsArticle> _articles = [];
  String _selectedCategory;
  String _searchQuery = '';
  String _apiKey;
  String _privateNote;
  bool _isLoading = false;
  bool _isShowingCachedData = false;
  String? _errorMessage;
  Timer? _debounce;

  NewsProvider(
      this._prefs,
      this._secureStorage, {
        required String initialCategory,
        required String initialApiKey,
        required String initialPrivateNote,
      })  : _selectedCategory = initialCategory,
        _apiKey = initialApiKey,
        _privateNote = initialPrivateNote;

  // --- Static Pre-loaders (called before runApp) ---

  static String loadInitialCategory(SharedPreferences prefs) {
    final saved = prefs.getString(_categoryKey);
    if (saved != null && categories.contains(saved)) return saved;
    return 'general';
  }

  static Future<String> loadInitialApiKey(FlutterSecureStorage storage) async {
    try {
      return (await storage.read(key: _apiKeyVaultKey)) ?? '';
    } catch (_) {
      return '';
    }
  }

  static Future<String> loadInitialPrivateNote(
      FlutterSecureStorage storage,
      ) async {
    try {
      return (await storage.read(key: _strategyNoteVaultKey)) ?? '';
    } catch (_) {
      return '';
    }
  }

  // --- Getters ---

  List<NewsArticle> get articles => List.unmodifiable(_articles);
  String get selectedCategory => _selectedCategory;
  String get searchQuery => _searchQuery;
  String get apiKey => _apiKey;
  String get privateNote => _privateNote;
  bool get hasApiKey => _apiKey.trim().isNotEmpty;
  bool get isLoading => _isLoading;
  bool get isShowingCachedData => _isShowingCachedData;
  String? get errorMessage => _errorMessage;

  /// Top 5 articles with valid images for the PageView Hero Carousel.
  List<NewsArticle> get topStories {
    final withImages =
    _articles.where((a) => a.image.startsWith('http')).toList();
    final source = withImages.isNotEmpty ? withImages : _articles;
    return source.take(5).toList();
  }

  /// Real-time filtered articles based on the debounced search query.
  List<NewsArticle> get filteredArticles {
    if (_searchQuery.trim().isEmpty) return _articles;
    final q = _searchQuery.toLowerCase();
    return _articles.where((article) {
      return article.headline.toLowerCase().contains(q) ||
          article.summary.toLowerCase().contains(q) ||
          article.source.toLowerCase().contains(q);
    }).toList();
  }

  /// Helper for Deep Linking (e.g., narxoz://store/product/123).
  NewsArticle? findArticleById(int id) {
    for (final article in _articles) {
      if (article.id == id) return article;
    }
    return _articles.isNotEmpty ? _articles.first : null;
  }

  // --- Networking: Market News ---

  Future<void> fetchNews({String? category, bool forceRefresh = false}) async {
    if (category != null && categories.contains(category)) {
      _selectedCategory = category;
      await _prefs.setString(_categoryKey, _selectedCategory);
    }

    if (!hasApiKey) {
      _articles = _loadCachedArticles(_selectedCategory);
      _isShowingCachedData = _articles.isNotEmpty;
      _errorMessage =
      'No Finnhub API key set. Open Settings (top right) to store your free key in the encrypted vault.';
      _isLoading = false;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _isShowingCachedData = false;
    notifyListeners();

    try {
      final uri = Uri.parse(
        '$_baseUrl/news?category=$_selectedCategory&token=${_apiKey.trim()}',
      );
      final response =
      await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          _articles = decoded
              .where((item) => item is Map<String, dynamic>)
              .map((item) => NewsArticle.fromJson(item as Map<String, dynamic>))
              .take(40)
              .toList();
          await _cacheArticles(_selectedCategory, _articles);
        } else {
          _errorMessage = 'Unexpected response format from Finnhub.';
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        _errorMessage =
        'Invalid Finnhub API key (HTTP ${response.statusCode}). Update your key in Settings.';
      } else if (response.statusCode == 429) {
        _errorMessage =
        'Finnhub rate limit reached (HTTP 429). Wait a moment and tap Retry.';
      } else {
        _errorMessage =
        'Market feed unavailable (HTTP ${response.statusCode}). Tap Retry.';
      }
    } on TimeoutException {
      _handleNetworkFailure('Request timed out after 10 seconds.');
    } catch (_) {
      _handleNetworkFailure(
        'Unable to reach Finnhub. Check your internet connection.',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void _handleNetworkFailure(String reason) {
    final cached = _loadCachedArticles(_selectedCategory);
    if (cached.isNotEmpty) {
      _articles = cached;
      _isShowingCachedData = true;
      _errorMessage = null;
    } else {
      _errorMessage = reason;
    }
  }

  // --- Networking: Live Stock Quote ---

  Future<StockQuote?> fetchQuote(String symbol) async {
    final cleaned = symbol.trim().toUpperCase();
    if (cleaned.isEmpty || !hasApiKey) return null;

    try {
      final uri = Uri.parse(
        '$_baseUrl/quote?symbol=$cleaned&token=${_apiKey.trim()}',
      );
      final response =
      await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final quote = StockQuote.fromJson(cleaned, decoded);
          return quote.isValid ? quote : null;
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // --- Real-Time Search with 400ms Debounce (+2 Bonus) ---

  void updateSearchQuery(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _searchQuery = query;
      notifyListeners();
    });
  }

  void clearSearch() {
    _debounce?.cancel();
    _searchQuery = '';
    notifyListeners();
  }

  // --- Encrypted Vault via flutter_secure_storage (+3 Bonus) ---

  Future<void> saveApiKey(String key) async {
    _apiKey = key.trim();
    await _secureStorage.write(key: _apiKeyVaultKey, value: _apiKey);
    notifyListeners();
  }

  Future<void> savePrivateNote(String note) async {
    _privateNote = note.trim();
    await _secureStorage.write(
      key: _strategyNoteVaultKey,
      value: _privateNote,
    );
    notifyListeners();
  }

  Future<void> clearVault() async {
    _apiKey = '';
    _privateNote = '';
    await _secureStorage.delete(key: _apiKeyVaultKey);
    await _secureStorage.delete(key: _strategyNoteVaultKey);
    notifyListeners();
  }

  // --- Local News Cache (Offline Support) ---

  Future<void> _cacheArticles(
      String category,
      List<NewsArticle> list,
      ) async {
    final encoded = jsonEncode(list.map((a) => a.toJson()).toList());
    await _prefs.setString('$_cachePrefix$category', encoded);
  }

  List<NewsArticle> _loadCachedArticles(String category) {
    final raw = _prefs.getString('$_cachePrefix$category');
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => NewsArticle.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}