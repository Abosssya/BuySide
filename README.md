# Buyside — Market News & Scenario Valuation App

A cross-platform Flutter application for tracking live financial market news, modeling probability-weighted Bear/Base/Bull stock valuations, and maintaining a persistent personal research journal.

Built as the Final Capstone Project (Variant 0) for **Mobile Development (RMPFlutter 3301)** at the **School of Digital Technologies, Narxoz University**.

---

## Key Features

### 1. Live Market Feed (`MarketFeedScreen`)
* Fetches live financial news via the **Finnhub REST API** across multiple categories (`General`, `Forex`, `Crypto`, `Merger`).
* Includes a **Hero Carousel** (`HeroCarousel`) for top stories, real-time keyword/ticker search, and **Pull-to-Refresh** (`RefreshIndicator`).
* Handles all three network states cleanly: **Loading Spinner → Success Feed → Error Screen with Retry** (plus automatic offline cache fallback when disconnected).

### 2. Clean Article Reader (`ArticleDetailScreen`)
* Dedicated, distraction-free reading view with smooth `Hero` image transitions, publisher badge, publication timestamp, headline, and article summary.

### 3. Standalone Scenario Valuation (`ValuationScreen`)
* Fetches live stock quotes (`Current`, `Open`, `High`, `Low`, `Prev Close`, daily `$` and `%` change) by ticker symbol from Finnhub.
* Auto-populates editable **Bear / Base / Bull** price targets (`-15%` / `+10%` / `+30%`) and probability weights (`25%` / `50%` / `25%`).
* Dynamically calculates:
  * **Probability-Weighted Target Price:** `E[P] = (Bear × Bear% + Base × Base% + Bull × Bull%) / (Bear% + Base% + Bull%)`
  * **Expected Return:** `E[R] = ((E[P] - Entry) / Entry) × 100`
  * **Conviction Stance Badge:** `STRONG BUY`, `OVERWEIGHT`, `HOLD`, or Bearish rating.
* Saves completed valuations and investment thesis notes directly to the Research Journal.

### 4. Research Journal (`ResearchJournalScreen`)
* Displays portfolio-level summary metrics (**Saved Memos**, **Bull / Bear split**, and **Average Expected Return**).
* Syncs live memo counts to the **Market Feed** top-bar badge via `Provider`.
* Supports **swipe-to-delete with Undo** (`Dismissible`) and a confirmed **Clear All** action.

### 5. Local Persistence & Secure Vault (`SettingsScreen`)
* **Pre-loaded State:** Dark/Light theme preference, saved research memos, and last selected news category are loaded from `SharedPreferences` *before* `runApp()` to prevent theme flicker and preserve state across full app restarts.
* **Encrypted Storage:** Finnhub API key and private research notes are stored securely using `flutter_secure_storage`.

---

## Project Architecture

```text
lib/
├── main.dart                     # App entry point, pre-loading, MultiProvider & routing
├── models/
│   ├── news_article.dart         # NewsArticle model with type-safe fromJson
│   ├── research_memo.dart        # ResearchMemo model, E[P], E[R], stance logic & JSON serialization
│   └── stock_quote.dart          # Finnhub live quote model with safe num-to-double parsing
├── providers/
│   ├── journal.dart              # JournalProvider (ChangeNotifier) + SharedPreferences persistence
│   ├── news.dart                 # NewsProvider (ChangeNotifier), Finnhub HTTP calls & offline cache
│   └── theme.dart                # ThemeProvider (ChangeNotifier) + persistent Dark/Light mode
├── screens/
│   ├── article_detail.dart       # Focused news article reader with Hero animation
│   ├── market_feed.dart          # Main feed, search, categories, carousel & error/retry UI
│   ├── research_journal.dart     # Saved memos list, summary stats & swipe-to-delete
│   ├── settings.dart             # Theme toggle, encrypted API key & private vault
│   └── valuation.dart            # Live quote lookup & Bear/Base/Bull valuation calculator
└── widgets/
    ├── hero.dart                 # Top stories PageView carousel widget
    ├── memo_card.dart            # Reusable valuation memo card
    └── news_card.dart            # Reusable market news card

Tech Stack
Framework: Flutter (Material 3) & Dart (Sound Null Safety)

State Management: provider (ChangeNotifier, MultiProvider, context.watch / context.read)

Networking: http + Finnhub REST API (/news, /quote)

Local Persistence: shared_preferences (JSON-encoded memos, theme, category, offline cache)

Secure Storage: flutter_secure_storage (encrypted KeyStore / Keychain for API key & private notes)

Getting Started
Prerequisites
Flutter SDK installed (flutter doctor)

A free API key from Finnhub.io

Run Locally
Bash
# 1. Clone the repository
git clone [https://github.com/Abosssya/BuySide.git](https://github.com/Abosssya/BuySide.git)
cd BuySide

# 2. Install dependencies
flutter pub get

# 3. Run on an Android Emulator, iOS Simulator, or Desktop
flutter run
API Key Setup
Launch the app and tap the Settings icon in the top-right corner.

Paste your Finnhub API key into the API Vault field and save.

Return to the Market Feed and pull down to load live news and stock quotes.
