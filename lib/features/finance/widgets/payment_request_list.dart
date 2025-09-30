import 'package:flutter/material.dart';
import '../../../core/models/finance.dart';

class PaymentRequestList extends StatelessWidget {
  final List<PaymentRequest> requests;
  final Function(PaymentRequest)? onRequestTap;
  final bool showActions;

  const PaymentRequestList({
    super.key,
    required this.requests,
    this.onRequestTap,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.payment_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 16),
            Text(
              'No payment requests',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Payment requests will appear here',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: !showActions,
      physics: showActions ? null : const NeverScrollableScrollPhysics(),
      itemCount: requests.length,
      itemBuilder: (context, index) {
        final request = requests[index];
        return _PaymentRequestListItem(
          request: request,
          onTap: onRequestTap != null
              ? () => onRequestTap!(request)
              : null,
          showActions: showActions,
        );
      },
    );
  }
}

class _PaymentRequestListItem extends StatelessWidget {
  final PaymentRequest request;
  final VoidCallback? onTap;
  final bool showActions;

  const _PaymentRequestListItem({
    required this.request,
    this.onTap,
    this.showActions = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color statusColor;
    IconData statusIcon;
    String statusText;

    if (request.isPaid) {
      statusColor = Colors.green;
      statusIcon = Icons.check_circle;
      statusText = 'Paid';
    } else if (request.isOverdue) {
      statusColor = Colors.red;
      statusIcon = Icons.warning;
      statusText = 'Overdue';
    } else if (request.isDueSoon) {
      statusColor = Colors.orange;
      statusIcon = Icons.schedule;
      statusText = 'Due Soon';
    } else {
      statusColor = Colors.blue;
      statusIcon = Icons.pending;
      statusText = 'Pending';
    }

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
        title: Text(
          request.description,
          style: theme.textTheme.bodyMedium?.copyWith(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Due: ${_formatDate(request.dueDate)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (request.preferredMethod != null) ...[
              const SizedBox(height: 2),
              Text(
                'Preferred: ${request.preferredMethod!.name}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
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
              request.formattedAmount,
              style: theme.textTheme.titleMedium?.copyWith(
                color: request.isPaid ? Colors.green : theme.colorScheme.primary,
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
                statusText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: statusColor,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        onTap: onTap,
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = date.difference(now);

    if (difference.isNegative) {
      final pastDifference = now.difference(date);
      if (pastDifference.inDays == 0) {
        return 'Today (overdue)';
      } else if (pastDifference.inDays == 1) {
        return 'Yesterday (overdue)';
      } else {
        return '${pastDifference.inDays} days ago (overdue)';
      }
    } else {
      if (difference.inDays == 0) {
        return 'Today';
      } else if (difference.inDays == 1) {
        return 'Tomorrow';
      } else if (difference.inDays < 7) {
        return 'In ${difference.inDays} days';
      } else {
        return '${date.day}/${date.month}/${date.year}';
      }
    }
  }
}