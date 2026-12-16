import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/journal.dart';
import '../widgets/memo_card.dart';

class ResearchJournalScreen extends StatelessWidget {
  const ResearchJournalScreen({super.key});

  Future<void> _confirmClearAll(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Research Journal?'),
        content: const Text(
          'This will permanently delete all saved valuation memos from your device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<JournalProvider>().clearAll();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('All research memos cleared.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Research Journal'),
        actions: [
          if (journal.count > 0)
            IconButton(
              tooltip: 'Clear all memos',
              onPressed: () => _confirmClearAll(context),
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: journal.memos.isEmpty
          ? _buildEmptyState(context)
          : Column(
        children: [
          _buildSummaryHeader(context, journal),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(top: 4, bottom: 24),
              itemCount: journal.memos.length,
              itemBuilder: (context, index) {
                final memo = journal.memos[index];

                return Dismissible(
                  key: ValueKey(memo.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.only(right: 20),
                    alignment: Alignment.centerRight,
                    decoration: BoxDecoration(
                      color: scheme.error,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Delete',
                          style: TextStyle(
                            color: scheme.onError,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.delete_outline_rounded,
                          color: scheme.onError,
                        ),
                      ],
                    ),
                  ),
                  onDismissed: (_) async {
                    final provider = context.read<JournalProvider>();
                    final messenger = ScaffoldMessenger.of(context);
                    final removed = await provider.removeMemoAt(index);

                    messenger.clearSnackBars();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'Deleted ${removed.ticker} memo.',
                        ),
                        action: SnackBarAction(
                          label: 'UNDO',
                          onPressed: () {
                            provider.insertMemoAt(index, removed);
                          },
                        ),
                      ),
                    );
                  },
                  child: MemoCard(memo: memo),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryHeader(BuildContext context, JournalProvider journal) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final avg = journal.averageExpectedReturn;
    final avgColor = avg >= 0 ? Colors.green.shade600 : Colors.red.shade600;
    final sign = avg >= 0 ? '+' : '';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SummaryStat(
              label: 'Saved Memos',
              value: '${journal.count}',
            ),
          ),
          Expanded(
            child: _SummaryStat(
              label: 'Bull / Bear',
              value: '${journal.bullishCount} / ${journal.bearishCount}',
            ),
          ),
          Expanded(
            child: _SummaryStat(
              label: 'Avg E[Return]',
              value: '$sign${avg.toStringAsFixed(1)}%',
              valueColor: avgColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.bookmark_border_rounded,
              size: 56,
              color: scheme.primary.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 12),
            Text(
              'No Research Memos Yet',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Open any news story from the Market Feed, model a Bear/Base/Bull valuation, and save your thesis here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded),
              label: const Text('Back to Market Feed'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _SummaryStat({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}