import 'package:flutter/material.dart';
import '../models/research_memo.dart';

class MemoCard extends StatelessWidget {
  final ResearchMemo memo;

  const MemoCard({
    super.key,
    required this.memo,
  });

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

  String _formatDate(DateTime dt) {
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$month-$day';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final stanceColor = _stanceColor(memo.stanceLabel);
    final returnColor =
    memo.isBullish ? Colors.green.shade600 : Colors.red.shade600;
    final sign = memo.isBullish ? '+' : '';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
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
                    memo.ticker,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: scheme.onPrimaryContainer,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: stanceColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    memo.stanceLabel,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: stanceColor,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  '$sign${memo.expectedReturnPct.toStringAsFixed(1)}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: returnColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              memo.articleHeadline,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MetricTile(
                    label: 'Entry',
                    value: '\$${memo.currentPrice.toStringAsFixed(2)}',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Target E[P]',
                    value: '\$${memo.expectedPrice.toStringAsFixed(2)}',
                  ),
                ),
                Expanded(
                  child: _MetricTile(
                    label: 'Bear / Bull',
                    value:
                    '\$${memo.bearPrice.toStringAsFixed(0)} / \$${memo.bullPrice.toStringAsFixed(0)}',
                  ),
                ),
              ],
            ),
            if (memo.thesisNote.trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  memo.thesisNote,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Saved ${_formatDate(memo.createdAt)} • Swipe left to delete',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({
    required this.label,
    required this.value,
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
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}