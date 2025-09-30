import 'package:flutter/material.dart';

class FinanceStatsCards extends StatelessWidget {
  final Map<String, dynamic> stats;

  const FinanceStatsCards({
    super.key,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 800;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: isLargeScreen ? 4 : 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: isLargeScreen ? 1.8 : 1.5,
      children: [
        _buildStatCard(
          'This Month Income',
          '\$${(stats['thisMonthIncome'] as double? ?? 0.0).toStringAsFixed(2)}',
          Icons.trending_up,
          Colors.green,
          context,
        ),
        _buildStatCard(
          'This Month Expenses',
          '\$${(stats['thisMonthExpenses'] as double? ?? 0.0).toStringAsFixed(2)}',
          Icons.trending_down,
          Colors.red,
          context,
        ),
        _buildStatCard(
          'Pending Payments',
          '\$${(stats['pendingPayments'] as double? ?? 0.0).toStringAsFixed(2)}',
          Icons.schedule,
          Colors.orange,
          context,
        ),
        _buildStatCard(
          'Total Transactions',
          '${stats['totalTransactions'] ?? 0}',
          Icons.receipt_long,
          Colors.blue,
          context,
        ),
      ],
    );
  }

  Widget _buildStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    BuildContext context,
  ) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 20,
                  ),
                ),
                const Spacer(),
                Icon(
                  Icons.more_vert,
                  color: theme.colorScheme.onSurfaceVariant,
                  size: 16,
                ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}