import 'package:flutter/material.dart';
import '../../../core/models/finance.dart';
import '../../../core/services/finance_service.dart';
import '../widgets/balance_card.dart';
import '../widgets/transaction_list_view.dart';
import '../widgets/finance_stats_cards.dart';
import '../widgets/payment_request_list.dart';
import '../widgets/send_money_dialog.dart';
import '../widgets/receive_money_dialog.dart';
import '../widgets/transaction_details_dialog.dart';

class FinanceScreen extends StatefulWidget {
  final String teacherId;

  const FinanceScreen({
    super.key,
    required this.teacherId,
  });

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen>
    with TickerProviderStateMixin {
  late TabController _tabController;
  final FinanceService _financeService = FinanceService.instance;

  Balance? _balance;
  List<Transaction> _transactions = [];
  List<PaymentRequest> _paymentRequests = [];
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadFinanceData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadFinanceData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        _financeService.getBalance(widget.teacherId),
        _financeService.getTransactions(widget.teacherId, limit: 50),
        _financeService.getPaymentRequests(widget.teacherId),
        _financeService.getFinanceStats(widget.teacherId),
      ]);

      setState(() {
        _balance = results[0] as Balance;
        _transactions = results[1] as List<Transaction>;
        _paymentRequests = results[2] as List<PaymentRequest>;
        _stats = results[3] as Map<String, dynamic>;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de chargement des données financières: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _toggleBalanceVisibility() async {
    try {
      await _financeService.toggleBalanceVisibility(widget.teacherId);
      await _loadFinanceData();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de mise à jour de la visibilité du solde: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _showSendMoneyDialog() {
    showDialog(
      context: context,
      builder: (context) => SendMoneyDialog(
        teacherId: widget.teacherId,
        currentBalance: _balance?.amount ?? 0.0,
        currency: _balance?.currency ?? 'USD',
        onSuccess: () {
          _loadFinanceData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Argent envoyé avec succès')),
          );
        },
      ),
    );
  }

  void _showReceiveMoneyDialog() {
    showDialog(
      context: context,
      builder: (context) => ReceiveMoneyDialog(
        teacherId: widget.teacherId,
        currency: _balance?.currency ?? 'USD',
        onSuccess: () {
          _loadFinanceData();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Paiement enregistré avec succès')),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Gestion Financière'),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                'Chargement des données financières...',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion Financière'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadFinanceData,
            tooltip: 'Actualiser',
          ),
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showTransactionFilters(),
            tooltip: 'Filtres',
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              switch (value) {
                case 'receive':
                  _showReceiveMoneyDialog();
                  break;
                case 'send':
                  _showSendMoneyDialog();
                  break;
                case 'payment_request':
                  _showCreatePaymentRequestDialog();
                  break;
                case 'export':
                  // TODO: Implement export functionality
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'receive',
                child: ListTile(
                  leading: Icon(Icons.add_circle, color: Colors.green),
                  title: Text('Recevoir de l\'Argent'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'send',
                child: ListTile(
                  leading: Icon(Icons.send, color: Colors.blue),
                  title: Text('Envoyer de l\'Argent'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'payment_request',
                child: ListTile(
                  leading: Icon(Icons.payment, color: Colors.orange),
                  title: Text('Demande de Paiement'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              const PopupMenuItem(
                value: 'export',
                child: ListTile(
                  leading: Icon(Icons.download),
                  title: Text('Exporter les Données'),
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Aperçu'),
            Tab(icon: Icon(Icons.receipt_long), text: 'Transactions'),
            Tab(icon: Icon(Icons.payment), text: 'Paiements'),
            Tab(icon: Icon(Icons.analytics), text: 'Analytiques'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Balance and Stats overview
          if (_balance != null) ...[
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  BalanceCard(
                    balance: _balance!,
                    onToggleVisibility: _toggleBalanceVisibility,
                  ),
                  const SizedBox(height: 12),
                  FinanceStatsCards(stats: _stats),
                ],
              ),
            ),
          ],

          // Main content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildTransactionsTab(),
                _buildPaymentRequestsTab(),
                _buildAnalyticsTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showReceiveMoneyDialog,
        icon: const Icon(Icons.add),
        label: const Text('Recevoir de l\'Argent'),
      ),
    );
  }


  Widget _buildOverviewTab() {
    return RefreshIndicator(
      onRefresh: _loadFinanceData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activité Récente',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TransactionListView(
              transactions: _transactions.take(5).toList(),
              onTransactionTap: (transaction) => _showTransactionDetails(transaction),
              showLoadMore: false,
            ),
            const SizedBox(height: 24),
            if (_paymentRequests.where((r) => !r.isPaid).isNotEmpty) ...[
              Text(
                'Paiements en Attente',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              PaymentRequestList(
                requests: _paymentRequests.where((r) => !r.isPaid).take(3).toList(),
                onRequestTap: (request) => _showPaymentRequestDetails(request),
                showActions: false,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionsTab() {
    return RefreshIndicator(
      onRefresh: _loadFinanceData,
      child: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher des transactions...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                // TODO: Implement transaction search filtering
              },
            ),
          ),

          // Transaction list
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TransactionListView(
                transactions: _transactions,
                onTransactionTap: (transaction) => _showTransactionDetails(transaction),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentRequestsTab() {
    return RefreshIndicator(
      onRefresh: _loadFinanceData,
      child: Column(
        children: [
          // Search bar
          Container(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Rechercher des demandes de paiement...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                // TODO: Implement payment request search filtering
              },
            ),
          ),

          // Payment request list
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: PaymentRequestList(
                requests: _paymentRequests,
                onRequestTap: (request) => _showPaymentRequestDetails(request),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyticsTab() {
    return RefreshIndicator(
      onRefresh: _loadFinanceData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Financial Analytics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            _buildAnalyticsCards(),
            const SizedBox(height: 24),
            _buildIncomeChart(),
          ],
        ),
      ),
    );
  }

  Widget _buildAnalyticsCards() {
    final theme = Theme.of(context);
    final incomeGrowth = _stats['incomeGrowth'] as double? ?? 0.0;

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildAnalyticsCard(
          'Revenus Mensuels',
          '\$${(_stats['thisMonthIncome'] as double? ?? 0.0).toStringAsFixed(2)}',
          incomeGrowth >= 0 ? Icons.trending_up : Icons.trending_down,
          incomeGrowth >= 0 ? Colors.green : Colors.red,
          '${incomeGrowth.toStringAsFixed(1)}%',
          theme,
        ),
        _buildAnalyticsCard(
          'Dépenses Mensuelles',
          '\$${(_stats['thisMonthExpenses'] as double? ?? 0.0).toStringAsFixed(2)}',
          Icons.shopping_cart,
          Colors.orange,
          'Ce mois',
          theme,
        ),
        _buildAnalyticsCard(
          'Paiements en Attente',
          '\$${(_stats['pendingPayments'] as double? ?? 0.0).toStringAsFixed(2)}',
          Icons.schedule,
          Colors.blue,
          '${_paymentRequests.where((r) => !r.isPaid).length} demandes',
          theme,
        ),
        _buildAnalyticsCard(
          'Total des Transactions',
          '${_stats['totalTransactions'] ?? 0}',
          Icons.receipt,
          Colors.purple,
          'Tout le temps',
          theme,
        ),
      ],
    );
  }

  Widget _buildAnalyticsCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String subtitle,
    ThemeData theme,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    subtitle,
                    style: theme.textTheme.bodySmall?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.headlineSmall?.copyWith(color: color),
            ),
            Text(
              title,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIncomeChart() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Revenus vs Dépenses',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            Container(
              height: 200,
              child: const Center(
                child: Text(
                  'Visualisation graphique à venir',
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  void _showTransactionDetails(Transaction transaction) {
    showDialog(
      context: context,
      builder: (context) => TransactionDetailsDialog(
        transaction: transaction,
      ),
    );
  }

  void _showPaymentRequestDetails(PaymentRequest request) {
    // Implement payment request details dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Payment request details coming soon')),
    );
  }

  void _showTransactionFilters() {
    // Implement transaction filters dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Transaction filters coming soon')),
    );
  }

  void _showCreatePaymentRequestDialog() {
    // Implement create payment request dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Create payment request coming soon')),
    );
  }
}