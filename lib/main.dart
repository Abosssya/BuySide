import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/news_article.dart';
import 'providers/journal.dart';
import 'providers/news.dart';
import 'providers/theme.dart';
import 'screens/article_detail.dart';
import 'screens/market_feed.dart';
import 'screens/research_journal.dart';
import 'screens/settings.dart';
import 'screens/valuation.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  const secureStorage = FlutterSecureStorage();

  final initialIsDark = ThemeProvider.loadInitialIsDark(prefs);
  final initialMemos = JournalProvider.loadInitialMemos(prefs);
  final initialCategory = NewsProvider.loadInitialCategory(prefs);
  final initialApiKey = await NewsProvider.loadInitialApiKey(secureStorage);
  final initialPrivateNote =
  await NewsProvider.loadInitialPrivateNote(secureStorage);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeProvider(
            prefs,
            initialIsDark: initialIsDark,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => JournalProvider(
            prefs,
            initialMemos: initialMemos,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => NewsProvider(
            prefs,
            secureStorage,
            initialCategory: initialCategory,
            initialApiKey: initialApiKey,
            initialPrivateNote: initialPrivateNote,
          ),
        ),
      ],
      child: const MarketPulseApp(),
    ),
  );
}

class MarketPulseApp extends StatelessWidget {
  const MarketPulseApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      title: 'MarketPulse Research',
      debugShowCheckedModeBanner: false,
      themeMode: themeProvider.themeMode,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14B8A6),
          brightness: Brightness.dark,
        ),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const MarketFeedScreen(),
        '/valuation': (context) => const ValuationScreen(),
        '/journal': (context) => const ResearchJournalScreen(),
        '/settings': (context) => const SettingsScreen(),
      },
      onGenerateRoute: (settings) {
        final name = settings.name ?? '';

        if (name == '/detail' && settings.arguments is Map) {
          final args = settings.arguments as Map;
          final article = args['article'];
          final heroTag = args['heroTag'];
          if (article is NewsArticle && heroTag is String) {
            return MaterialPageRoute(
              builder: (_) => ArticleDetailScreen(
                article: article,
                heroTag: heroTag,
              ),
            );
          }
        }

        final uri = Uri.tryParse(name);
        if (uri != null && uri.pathSegments.length >= 2) {
          final id = int.tryParse(uri.pathSegments.last);
          if (id != null) {
            return MaterialPageRoute(
              builder: (context) {
                final article =
                context.read<NewsProvider>().findArticleById(id);
                if (article == null) {
                  return const MarketFeedScreen();
                }
                return ArticleDetailScreen(
                  article: article,
                  heroTag: article.heroTag,
                );
              },
            );
          }
        }

        return MaterialPageRoute(
          builder: (_) => const MarketFeedScreen(),
        );
      },
    );
  }
}