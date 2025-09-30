import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/models/finance.dart';

class TransactionDetailsDialog extends StatelessWidget {
  final Transaction transaction;

  const TransactionDetailsDialog({
    super.key,
    required this.transaction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 600;

    return Dialog(
      child: Container(
        width: isLargeScreen ? 500 : size.width * 0.9,
        constraints: BoxConstraints(
          maxHeight: size.height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _getStatusColor(transaction.status).withValues(alpha: 0.1),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getStatusColor(transaction.status).withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      _getTransactionIcon(transaction.type),
                      color: _getStatusColor(transaction.status),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Transaction Details',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: _getStatusColor(transaction.status),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          transaction.typeDisplayName,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),

            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Amount and Status
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailCard(
                            'Amount',
                            '${transaction.isIncoming ? '+' : '-'}${transaction.formattedAmount}',
                            transaction.isIncoming ? Icons.add_circle : Icons.remove_circle,
                            transaction.isIncoming ? Colors.green : Colors.red,
                            theme,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildDetailCard(
                            'Status',
                            transaction.statusDisplayName,
                            _getStatusIcon(transaction.status),
                            _getStatusColor(transaction.status),
                            theme,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Basic Information
                    _buildSection(
                      'Basic Information',
                      [
                        _buildDetailRow('Transaction ID', transaction.id, Icons.tag, theme),
                        if (transaction.reference != null)
                          _buildDetailRow('Reference', transaction.reference!, Icons.receipt, theme),
                        _buildDetailRow('Payment Method', transaction.paymentMethodDisplayName, Icons.payment, theme),
                        if (transaction.description != null)
                          _buildDetailRow('Description', transaction.description!, Icons.description, theme),
                      ],
                      theme,
                    ),

                    // Dates
                    _buildSection(
                      'Timeline',
                      [
                        _buildDetailRow('Created', _formatDateTime(transaction.createdAt), Icons.schedule, theme),
                        if (transaction.completedAt != null)
                          _buildDetailRow('Completed', _formatDateTime(transaction.completedAt!), Icons.check_circle, theme),
                        _buildDetailRow('Last Updated', _formatDateTime(transaction.updatedAt), Icons.update, theme),
                      ],
                      theme,
                    ),

                    // Related Information
                    if (_hasRelatedInfo())
                      _buildSection(
                        'Related Information',
                        [
                          if (transaction.relatedStudentId != null)
                            _buildDetailRow('Student ID', transaction.relatedStudentId!, Icons.person, theme),
                          if (transaction.relatedCourseId != null)
                            _buildDetailRow('Course ID', transaction.relatedCourseId!, Icons.school, theme),
                          if (transaction.relatedSyllabusId != null)
                            _buildDetailRow('Syllabus ID', transaction.relatedSyllabusId!, Icons.book, theme),
                          if (transaction.fromAccountId != null)
                            _buildDetailRow('From Account', transaction.fromAccountId!, Icons.account_circle, theme),
                          if (transaction.toAccountId != null)
                            _buildDetailRow('To Account', transaction.toAccountId!, Icons.account_circle_outlined, theme),
                        ],
                        theme,
                      ),

                    // Metadata
                    if (transaction.metadata != null && transaction.metadata!.isNotEmpty)
                      _buildSection(
                        'Additional Information',
                        transaction.metadata!.entries.map((entry) =>
                          _buildDetailRow(
                            entry.key.replaceAll('_', ' ').split(' ').map((word) =>
                              word.isEmpty ? '' : word[0].toUpperCase() + word.substring(1)
                            ).join(' '),
                            entry.value.toString(),
                            Icons.info,
                            theme,
                          )
                        ).toList(),
                        theme,
                      ),
                  ],
                ),
              ),
            ),

            // Actions
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _copyTransactionDetails(context),
                      icon: const Icon(Icons.copy),
                      label: const Text('Copy Details'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _exportTransaction(context),
                      icon: const Icon(Icons.share),
                      label: const Text('Share'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard(String title, String value, IconData icon, Color color, ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> children, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: children,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, IconData icon, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  bool _hasRelatedInfo() {
    return transaction.relatedStudentId != null ||
           transaction.relatedCourseId != null ||
           transaction.relatedSyllabusId != null ||
           transaction.fromAccountId != null ||
           transaction.toAccountId != null;
  }

  Color _getStatusColor(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed:
        return Colors.green;
      case TransactionStatus.pending:
        return Colors.orange;
      case TransactionStatus.failed:
        return Colors.red;
      case TransactionStatus.cancelled:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(TransactionStatus status) {
    switch (status) {
      case TransactionStatus.completed:
        return Icons.check_circle;
      case TransactionStatus.pending:
        return Icons.schedule;
      case TransactionStatus.failed:
        return Icons.error;
      case TransactionStatus.cancelled:
        return Icons.cancel;
    }
  }

  IconData _getTransactionIcon(TransactionType type) {
    switch (type) {
      case TransactionType.received:
        return Icons.call_received;
      case TransactionType.sent:
        return Icons.call_made;
      case TransactionType.refund:
        return Icons.undo;
      case TransactionType.fee:
        return Icons.account_balance;
      case TransactionType.penalty:
        return Icons.warning;
    }
  }

  String _formatDateTime(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays == 0) {
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return 'Today at $hour:$minute';
    } else if (difference.inDays == 1) {
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return 'Yesterday at $hour:$minute';
    } else if (difference.inDays < 7) {
      final weekday = _getWeekday(date.weekday);
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$weekday at $hour:$minute';
    } else {
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;
      final hour = date.hour.toString().padLeft(2, '0');
      final minute = date.minute.toString().padLeft(2, '0');
      return '$day/$month/$year at $hour:$minute';
    }
  }

  String _getWeekday(int weekday) {
    switch (weekday) {
      case 1: return 'Monday';
      case 2: return 'Tuesday';
      case 3: return 'Wednesday';
      case 4: return 'Thursday';
      case 5: return 'Friday';
      case 6: return 'Saturday';
      case 7: return 'Sunday';
      default: return 'Unknown';
    }
  }

  void _copyTransactionDetails(BuildContext context) {
    final details = '''
Transaction Details
==================
ID: ${transaction.id}
Type: ${transaction.typeDisplayName}
Amount: ${transaction.isIncoming ? '+' : '-'}${transaction.formattedAmount}
Status: ${transaction.statusDisplayName}
Payment Method: ${transaction.paymentMethodDisplayName}
${transaction.reference != null ? 'Reference: ${transaction.reference}\n' : ''}
${transaction.description != null ? 'Description: ${transaction.description}\n' : ''}
Created: ${_formatDateTime(transaction.createdAt)}
${transaction.completedAt != null ? 'Completed: ${_formatDateTime(transaction.completedAt!)}\n' : ''}
Last Updated: ${_formatDateTime(transaction.updatedAt)}
${transaction.relatedStudentId != null ? 'Student ID: ${transaction.relatedStudentId}\n' : ''}
${transaction.relatedCourseId != null ? 'Course ID: ${transaction.relatedCourseId}\n' : ''}
${transaction.relatedSyllabusId != null ? 'Syllabus ID: ${transaction.relatedSyllabusId}\n' : ''}
''';

    Clipboard.setData(ClipboardData(text: details));

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Transaction details copied to clipboard'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _exportTransaction(BuildContext context) {
    // TODO: Implement proper sharing functionality
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Export functionality coming soon'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}