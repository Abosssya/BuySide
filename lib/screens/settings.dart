import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/news.dart';
import '../providers/theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyController = TextEditingController();
  final _privateNoteController = TextEditingController();

  bool _obscureApiKey = true;
  bool _isSavingVault = false;

  @override
  void initState() {
    super.initState();
    final news = context.read<NewsProvider>();
    _apiKeyController.text = news.apiKey;
    _privateNoteController.text = news.privateNote;
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    _privateNoteController.dispose();
    super.dispose();
  }

  Future<void> _saveVault() async {
    setState(() => _isSavingVault = true);

    final news = context.read<NewsProvider>();
    await news.saveApiKey(_apiKeyController.text);
    await news.savePrivateNote(_privateNoteController.text);

    if (news.hasApiKey) {
      await news.fetchNews(forceRefresh: true);
    }

    if (!mounted) return;
    setState(() => _isSavingVault = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          news.hasApiKey
              ? 'Encrypted vault saved and market feed refreshed.'
              : 'Encrypted vault updated.',
        ),
      ),
    );
  }

  Future<void> _confirmClearVault() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Encrypted Vault?'),
        content: const Text(
          'This will erase your stored Finnhub API key and private strategy note from secure storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear Vault'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await context.read<NewsProvider>().clearVault();
      if (!mounted) return;
      _apiKeyController.clear();
      _privateNoteController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Encrypted vault cleared.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();
    final news = context.watch<NewsProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Vault'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Text(
            'Appearance',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: SwitchListTile(
              title: const Text(
                'Dark Mode',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Saved locally via SharedPreferences across restarts.',
              ),
              secondary: Icon(
                themeProvider.isDark
                    ? Icons.dark_mode_rounded
                    : Icons.light_mode_rounded,
              ),
              value: themeProvider.isDark,
              onChanged: (value) =>
                  context.read<ThemeProvider>().setDark(value),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'Encrypted Vault',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: (news.hasApiKey
                      ? Colors.green.shade700
                      : Colors.amber.shade800)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  news.hasApiKey ? 'KEY ACTIVE' : 'KEY MISSING',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: news.hasApiKey
                        ? Colors.green.shade700
                        : Colors.amber.shade800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Stored with flutter_secure_storage (Android Keystore / iOS Keychain).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _apiKeyController,
                    obscureText: _obscureApiKey,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: 'Finnhub API Key',
                      hintText: 'Paste your free finnhub.io token',
                      prefixIcon: const Icon(Icons.vpn_key_outlined),
                      suffixIcon: IconButton(
                        tooltip: _obscureApiKey ? 'Show key' : 'Hide key',
                        icon: Icon(
                          _obscureApiKey
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () {
                          setState(() => _obscureApiKey = !_obscureApiKey);
                        },
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _privateNoteController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      labelText: 'Private Strategy Note',
                      hintText:
                      'Personal risk limits, position sizing rules, or private watchlist notes...',
                      alignLabelWithHint: true,
                      prefixIcon: const Padding(
                        padding: EdgeInsets.only(bottom: 56),
                        child: Icon(Icons.lock_outline_rounded),
                      ),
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
                      onPressed: _isSavingVault ? null : _saveVault,
                      icon: _isSavingVault
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.shield_outlined),
                      label: const Text('Save to Encrypted Vault'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _isSavingVault ? null : _confirmClearVault,
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Clear Vault'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Storage Architecture',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InfoRow(
                  icon: Icons.tune_rounded,
                  title: 'SharedPreferences',
                  subtitle:
                  'Theme mode, default news category, offline news cache, and saved research memos.',
                ),
                const Divider(height: 20),
                _InfoRow(
                  icon: Icons.enhanced_encryption_outlined,
                  title: 'FlutterSecureStorage',
                  subtitle:
                  'Hardware-backed encryption for your Finnhub API key and private strategy note.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: scheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}