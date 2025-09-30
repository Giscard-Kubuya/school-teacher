import 'package:flutter/material.dart';
import '../../../core/models/finance.dart';
import '../../../core/services/finance_service.dart';

class TransactionListView extends StatelessWidget {
  final List<Transaction> transactions;
  final Function(Transaction)? onTransactionTap;
  final bool showLoadMore;
  final bool showSyncStatus;

  const TransactionListView({
    super.key,
    required this.transactions,
    this.onTransactionTap,
    this.showLoadMore = true,
    this.showSyncStatus = true,
  });

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No transactions yet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your transaction history will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: !showLoadMore,
      physics: showLoadMore ? null : const NeverScrollableScrollPhysics(),
      itemCount: transactions.length + (showLoadMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (showLoadMore && index == transactions.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: TextButton(
                onPressed: () {
                  // Implement load more functionality
                },
                child: const Text('Load More'),
              ),
            ),
          );
        }

        final transaction = transactions[index];
        return _TransactionListItem(
          transaction: transaction,
          showSyncStatus: showSyncStatus,
          onTap: onTransactionTap != null
              ? () => onTransactionTap!(transaction)
              : null,
        );
      },
    );
  }
}

class _TransactionListItem extends StatefulWidget {
  final Transaction transaction;
  final VoidCallback? onTap;
  final bool showSyncStatus;

  const _TransactionListItem({
    required this.transaction,
    this.onTap,
    this.showSyncStatus = true,
  });

  @override
  State<_TransactionListItem> createState() => _TransactionListItemState();
}

class _TransactionListItemState extends State<_TransactionListItem> {
  Map<String, dynamic>? _syncInfo;

  @override
  void initState() {
    super.initState();
    if (widget.showSyncStatus) {
      _loadSyncInfo();
    }
  }

  Future<void> _loadSyncInfo() async {
    try {
      final financeService = FinanceService.instance;
      final allTransactionsWithSync = await financeService
          .getTransactionsWithSyncInfo(widget.transaction.teacherId);

      final syncInfo = allTransactionsWithSync.firstWhere(
        (t) => t['id'] == widget.transaction.id,
        orElse: () => {},
      );

      if (mounted) {
        setState(() {
          _syncInfo = syncInfo;
        });
      }
    } catch (e) {
      // Silently fail - sync info is optional
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final transaction = widget.transaction;

    Color statusColor;
    IconData statusIcon;

    switch (transaction.status) {
      case TransactionStatus.completed:
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case TransactionStatus.pending:
        statusColor = Colors.orange;
        statusIcon = Icons.schedule;
        break;
      case TransactionStatus.failed:
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      case TransactionStatus.cancelled:
        statusColor = Colors.grey;
        statusIcon = Icons.cancel;
        break;
    }

    final isIncoming = transaction.isIncoming;
    final amountColor = isIncoming ? Colors.green : Colors.red;
    final amountPrefix = isIncoming ? '+' : '-';

    // Get sync status info
    final syncStatus = _syncInfo?['sync_status'] as String?;
    final isDirty = (_syncInfo?['is_dirty'] as int?) == 1;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            statusIcon,
            color: statusColor,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                transaction.description ?? transaction.typeDisplayName,
                style: theme.textTheme.bodyMedium?.copyWith(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.showSyncStatus && _syncInfo != null) ...[
              const SizedBox(width: 8),
              _buildSyncIndicator(syncStatus, isDirty),
            ],
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${transaction.paymentMethodDisplayName} • ${_formatDate(transaction.createdAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (transaction.reference != null) ...[
              const SizedBox(height: 2),
              Text(
                'Ref: ${transaction.reference}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '$amountPrefix${transaction.formattedAmount}',
              style: theme.textTheme.titleMedium?.copyWith(
                color: amountColor,
                fontWeight: FontWeight.w600,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                transaction.statusDisplayName,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        onTap: widget.onTap,
      ),
    );
  }

  Widget _buildSyncIndicator(String? syncStatus, bool isDirty) {
    IconData icon;
    Color color;
    String tooltip;

    if (syncStatus == 'synced' && !isDirty) {
      icon = Icons.cloud_done;
      color = Colors.green;
      tooltip = 'Synced';
    } else if (syncStatus == 'pending' || isDirty) {
      icon = Icons.cloud_upload;
      color = Colors.orange;
      tooltip = 'Pending sync';
    } else if (syncStatus == 'syncing') {
      icon = Icons.cloud_sync;
      color = Colors.blue;
      tooltip = 'Syncing...';
    } else if (syncStatus == 'error') {
      icon = Icons.cloud_off;
      color = Colors.red;
      tooltip = 'Sync error';
    } else {
      icon = Icons.cloud_queue;
      color = Colors.grey;
      tooltip = 'Not synced';
    }

    return Tooltip(
      message: tooltip,
      child: Icon(
        icon,
        size: 16,
        color: color,
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }
}