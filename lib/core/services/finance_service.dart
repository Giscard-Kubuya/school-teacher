import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/finance.dart';
import 'local_storage_service.dart';
import '../sync/transaction_sync_service.dart';
import '../sync/sync_models.dart';
import 'database_service.dart';

class FinanceService {
  static FinanceService? _instance;
  static FinanceService get instance => _instance ??= FinanceService._();
  FinanceService._();

  final LocalStorageService _storage = LocalStorageService.instance;
  final DatabaseService _database = DatabaseService.instance;
  TransactionSyncService? _syncService;

  TransactionSyncService get syncService {
    _syncService ??= TransactionSyncService.instance;
    return _syncService!;
  }

  static const String _balanceKey = 'teacher_balance';
  static const String _transactionsKey = 'teacher_transactions';
  static const String _paymentRequestsKey = 'teacher_payment_requests';

  Balance? _cachedBalance;
  List<Transaction>? _cachedTransactions;
  List<PaymentRequest>? _cachedPaymentRequests;

  Future<Balance> getBalance(String teacherId) async {
    if (_cachedBalance?.teacherId == teacherId) {
      return _cachedBalance!;
    }

    try {
      final balanceData = _storage.getString(_balanceKey);
      if (balanceData != null) {
        final balanceJson = jsonDecode(balanceData) as Map<String, dynamic>;
        final balance = Balance.fromJson(balanceJson);
        if (balance.teacherId == teacherId) {
          _cachedBalance = balance;
          return balance;
        }
      }
    } catch (e) {
      debugPrint('Error loading balance: $e');
    }

    final defaultBalance = Balance(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      teacherId: teacherId,
      amount: 0.0,
      currency: 'USD',
      lastUpdated: DateTime.now(),
      isVisible: false,
    );

    await _saveBalance(defaultBalance);
    _cachedBalance = defaultBalance;
    return defaultBalance;
  }

  Future<void> updateBalance(Balance balance) async {
    await _saveBalance(balance);
    _cachedBalance = balance;
  }

  Future<void> toggleBalanceVisibility(String teacherId) async {
    final currentBalance = await getBalance(teacherId);
    final updatedBalance = currentBalance.copyWith(
      isVisible: !currentBalance.isVisible,
      lastUpdated: DateTime.now(),
    );
    await updateBalance(updatedBalance);
  }

  Future<void> _saveBalance(Balance balance) async {
    try {
      final balanceJson = jsonEncode(balance.toJson());
      await _storage.setString(_balanceKey, balanceJson);
    } catch (e) {
      debugPrint('Error saving balance: $e');
      throw Exception('Failed to save balance');
    }
  }

  /// Get transactions from DATABASE (with sync support)
  Future<List<Transaction>> getTransactions(
    String teacherId, {
    TransactionType? type,
    TransactionStatus? status,
    DateTime? fromDate,
    DateTime? toDate,
    int? limit,
  }) async {
    debugPrint('📊 Loading transactions from DATABASE for teacher: $teacherId');

    try {
      final db = await _database.database;
      final List<String> whereConditions = ['teacher_id = ?'];
      final List<dynamic> whereArgs = [teacherId];

      if (type != null) {
        whereConditions
            .add('transaction_type = ?'); // Fixed: use transaction_type
        whereArgs.add(type.name);
      }

      if (status != null) {
        whereConditions.add('status = ?');
        whereArgs.add(status.name);
      }

      if (fromDate != null) {
        whereConditions.add('created_at >= ?');
        whereArgs.add(fromDate.toIso8601String());
      }

      if (toDate != null) {
        whereConditions.add('created_at <= ?');
        whereArgs.add(toDate.toIso8601String());
      }

      final maps = await db.query(
        'finance_transactions',
        where: whereConditions.join(' AND '),
        whereArgs: whereArgs,
        orderBy: 'created_at DESC',
        limit: limit,
      );

      final transactions = maps.map((map) => Transaction.fromMap(map)).toList();

      debugPrint('✅ Loaded ${transactions.length} transactions from DATABASE');
      return transactions;
    } catch (e, stackTrace) {
      debugPrint('❌ Error loading transactions from database: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get transactions with sync status (for debugging)
  Future<List<Map<String, dynamic>>> getTransactionsWithSyncInfo(
      String teacherId) async {
    debugPrint(
        '🔍 Loading transactions WITH SYNC INFO for teacher: $teacherId');

    try {
      final db = await _database.database;
      final maps = await db.query(
        'finance_transactions',
        where: 'teacher_id = ?',
        whereArgs: [teacherId],
        orderBy: 'created_at DESC',
      );

      debugPrint('✅ Found ${maps.length} transactions with sync info');

      // Return with sync metadata visible
      return maps.map((map) {
        return {
          'id': map['id'],
          'description': map['description'],
          'amount': map['amount'],
          'status': map['status'],
          'type': map['transaction_type'], // Fixed: use transaction_type
          'created_at': map['created_at'],
          // SYNC METADATA
          'sync_status': map['sync_status'] ?? 'unknown',
          'is_dirty': map['is_dirty'] ?? 0,
          'sync_version': map['sync_version'] ?? 0,
          'last_synced_at': map['last_synced_at'],
        };
      }).toList();
    } catch (e, stackTrace) {
      debugPrint('❌ Error loading transactions with sync info: $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Create transaction (WITH SYNC) - This is the main method to use
  Future<Transaction> createTransaction(Transaction transaction) async {
    debugPrint('📝 Creating transaction WITH SYNC: ${transaction.description}');

    // Use the sync-enabled method
    await createTransactionWithSync(transaction);

    return transaction;
  }

  /// Update transaction (WITH SYNC) - This is the main method to use
  Future<Transaction> updateTransaction(Transaction transaction) async {
    debugPrint('📝 Updating transaction WITH SYNC: ${transaction.id}');

    // Use the sync-enabled method
    await updateTransactionWithSync(transaction);

    return transaction;
  }

  /// Delete transaction (WITH SYNC) - This is the main method to use
  Future<void> deleteTransaction(String transactionId, String teacherId) async {
    debugPrint('📝 Deleting transaction WITH SYNC: $transactionId');

    // Use the sync-enabled method
    await deleteTransactionWithSync(transactionId);
  }

  Future<void> _updateBalanceFromTransaction(Transaction transaction) async {
    final currentBalance = await getBalance(transaction.teacherId);
    double newAmount = currentBalance.amount;

    if (transaction.isIncoming) {
      newAmount += transaction.amount;
    } else if (transaction.isOutgoing) {
      newAmount -= transaction.amount;
    }

    final updatedBalance = currentBalance.copyWith(
      amount: newAmount,
      lastUpdated: DateTime.now(),
    );

    await updateBalance(updatedBalance);
  }

  Future<void> _reverseBalanceFromTransaction(Transaction transaction) async {
    final currentBalance = await getBalance(transaction.teacherId);
    double newAmount = currentBalance.amount;

    if (transaction.isIncoming) {
      newAmount -= transaction.amount;
    } else if (transaction.isOutgoing) {
      newAmount += transaction.amount;
    }

    final updatedBalance = currentBalance.copyWith(
      amount: newAmount,
      lastUpdated: DateTime.now(),
    );

    await updateBalance(updatedBalance);
  }

  // OLD LocalStorage methods - DEPRECATED, kept only for migration
  @deprecated
  Future<void> _loadTransactions(String teacherId) async {
    debugPrint(
        '⚠️ DEPRECATED: _loadTransactions - Use getTransactions() instead');
    if (_cachedTransactions != null) return;
    _cachedTransactions = [];
  }

  @deprecated
  Future<void> _saveTransactions() async {
    debugPrint(
        '⚠️ DEPRECATED: _saveTransactions - Data now stored in database');
  }

  Future<Transaction> processPayment({
    required String teacherId,
    required String studentId,
    required double amount,
    required String currency,
    required String description,
    required PaymentMethod paymentMethod,
    String? courseId,
    String? syllabusId,
  }) async {
    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      teacherId: teacherId,
      type: TransactionType.received,
      amount: amount,
      currency: currency,
      description: description,
      reference: 'PAY-${DateTime.now().millisecondsSinceEpoch}',
      status: TransactionStatus.completed,
      paymentMethod: paymentMethod,
      relatedStudentId: studentId,
      relatedCourseId: courseId,
      relatedSyllabusId: syllabusId,
      createdAt: DateTime.now(),
      completedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return await createTransaction(transaction);
  }

  Future<Transaction> sendMoney({
    required String teacherId,
    required double amount,
    required String currency,
    required String description,
    required PaymentMethod paymentMethod,
    required String toAccountId,
  }) async {
    final currentBalance = await getBalance(teacherId);

    if (currentBalance.amount < amount) {
      throw Exception('Insufficient balance');
    }

    final transaction = Transaction(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      teacherId: teacherId,
      type: TransactionType.sent,
      amount: amount,
      currency: currency,
      description: description,
      reference: 'SEND-${DateTime.now().millisecondsSinceEpoch}',
      status: TransactionStatus.completed,
      paymentMethod: paymentMethod,
      toAccountId: toAccountId,
      createdAt: DateTime.now(),
      completedAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    return await createTransaction(transaction);
  }

  Future<List<PaymentRequest>> getPaymentRequests(
    String teacherId, {
    bool? isPaid,
    bool? isOverdue,
  }) async {
    await _loadPaymentRequests(teacherId);

    var requests =
        _cachedPaymentRequests!.where((r) => r.teacherId == teacherId).toList();

    if (isPaid != null) {
      requests = requests.where((r) => r.isPaid == isPaid).toList();
    }

    if (isOverdue != null && isOverdue) {
      requests = requests.where((r) => r.isOverdue).toList();
    }

    requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return requests;
  }

  Future<PaymentRequest> createPaymentRequest(PaymentRequest request) async {
    await _loadPaymentRequests(request.teacherId);

    _cachedPaymentRequests!.add(request);
    await _savePaymentRequests();
    return request;
  }

  Future<PaymentRequest> markPaymentRequestAsPaid(
    String requestId,
    String teacherId,
    String transactionId,
  ) async {
    await _loadPaymentRequests(teacherId);

    final index = _cachedPaymentRequests!.indexWhere((r) => r.id == requestId);
    if (index == -1) {
      throw Exception('Payment request not found');
    }

    final updatedRequest = _cachedPaymentRequests![index].copyWith(
      isPaid: true,
      transactionId: transactionId,
      paidAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    _cachedPaymentRequests![index] = updatedRequest;
    await _savePaymentRequests();
    return updatedRequest;
  }

  Future<void> _loadPaymentRequests(String teacherId) async {
    if (_cachedPaymentRequests != null) return;

    try {
      final requestsData = _storage.getString(_paymentRequestsKey);
      if (requestsData != null) {
        final requestsList = jsonDecode(requestsData) as List<dynamic>;
        _cachedPaymentRequests = requestsList
            .map(
                (json) => PaymentRequest.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        _cachedPaymentRequests = [];
        await _createSamplePaymentRequests(teacherId);
      }
    } catch (e) {
      debugPrint('Error loading payment requests: $e');
      _cachedPaymentRequests = [];
      await _createSamplePaymentRequests(teacherId);
    }
  }

  Future<void> _savePaymentRequests() async {
    try {
      final requestsJson = jsonEncode(
        _cachedPaymentRequests!.map((r) => r.toJson()).toList(),
      );
      await _storage.setString(_paymentRequestsKey, requestsJson);
    } catch (e) {
      debugPrint('Error saving payment requests: $e');
      throw Exception('Failed to save payment requests');
    }
  }

  Future<Map<String, dynamic>> getFinanceStats(String teacherId) async {
    final transactions = await getTransactions(teacherId);
    final paymentRequests = await getPaymentRequests(teacherId);
    final balance = await getBalance(teacherId);

    final now = DateTime.now();
    final thisMonth = DateTime(now.year, now.month, 1);
    final lastMonth = DateTime(now.year, now.month - 1, 1);

    final thisMonthTransactions = transactions
        .where((t) =>
            t.createdAt.isAfter(thisMonth) &&
            t.status == TransactionStatus.completed)
        .toList();

    final lastMonthTransactions = transactions
        .where((t) =>
            t.createdAt.isAfter(lastMonth) &&
            t.createdAt.isBefore(thisMonth) &&
            t.status == TransactionStatus.completed)
        .toList();

    final thisMonthIncome = thisMonthTransactions
        .where((t) => t.isIncoming)
        .fold(0.0, (sum, t) => sum + t.amount);

    final lastMonthIncome = lastMonthTransactions
        .where((t) => t.isIncoming)
        .fold(0.0, (sum, t) => sum + t.amount);

    final thisMonthExpenses = thisMonthTransactions
        .where((t) => t.isOutgoing)
        .fold(0.0, (sum, t) => sum + t.amount);

    final pendingPayments = paymentRequests
        .where((r) => !r.isPaid)
        .fold(0.0, (sum, r) => sum + r.amount);

    final overduePayments = paymentRequests.where((r) => r.isOverdue).length;

    return {
      'currentBalance': balance.amount,
      'currency': balance.currency,
      'thisMonthIncome': thisMonthIncome,
      'lastMonthIncome': lastMonthIncome,
      'thisMonthExpenses': thisMonthExpenses,
      'pendingPayments': pendingPayments,
      'overduePayments': overduePayments,
      'totalTransactions': transactions.length,
      'recentTransactions': transactions.take(5).toList(),
      'incomeGrowth': lastMonthIncome > 0
          ? ((thisMonthIncome - lastMonthIncome) / lastMonthIncome * 100)
          : 0.0,
    };
  }

  Future<void> _createSampleTransactions(String teacherId) async {
    final random = Random();
    final now = DateTime.now();

    final sampleTransactions = <Transaction>[];

    for (int i = 0; i < 10; i++) {
      final createdAt = now.subtract(Duration(days: random.nextInt(30)));
      final isIncoming = random.nextBool();
      final amount = (random.nextDouble() * 200 + 50).roundToDouble();

      sampleTransactions.add(Transaction(
        id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
        teacherId: teacherId,
        type: isIncoming ? TransactionType.received : TransactionType.sent,
        amount: amount,
        currency: 'USD',
        description: isIncoming
            ? 'Payment for ${[
                'Math Course',
                'Science Lab',
                'Literature Class',
                'History Tutorial'
              ][random.nextInt(4)]}'
            : 'Payment to ${[
                'University',
                'Library',
                'Supplies Store',
                'Transport'
              ][random.nextInt(4)]}',
        reference:
            '${isIncoming ? 'REC' : 'SEND'}-${createdAt.millisecondsSinceEpoch}',
        status: TransactionStatus.completed,
        paymentMethod:
            PaymentMethod.values[random.nextInt(PaymentMethod.values.length)],
        relatedStudentId: isIncoming ? 'student_${random.nextInt(100)}' : null,
        createdAt: createdAt,
        completedAt: createdAt.add(Duration(minutes: random.nextInt(60))),
        updatedAt: createdAt.add(Duration(minutes: random.nextInt(60))),
      ));
    }

    _cachedTransactions!.addAll(sampleTransactions);
    await _saveTransactions();

    double totalBalance = 0.0;
    for (final transaction in sampleTransactions) {
      if (transaction.isIncoming) {
        totalBalance += transaction.amount;
      } else {
        totalBalance -= transaction.amount;
      }
    }

    final balance = await getBalance(teacherId);
    await updateBalance(balance.copyWith(
      amount: totalBalance,
      lastUpdated: DateTime.now(),
    ));
  }

  Future<void> _createSamplePaymentRequests(String teacherId) async {
    final random = Random();
    final now = DateTime.now();

    final sampleRequests = <PaymentRequest>[];

    for (int i = 0; i < 5; i++) {
      final createdAt = now.subtract(Duration(days: random.nextInt(15)));
      final dueDate = now.add(Duration(days: random.nextInt(30) - 5));
      final amount = (random.nextDouble() * 150 + 25).roundToDouble();

      sampleRequests.add(PaymentRequest(
        id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
        teacherId: teacherId,
        studentId: 'student_${random.nextInt(100)}',
        courseId: random.nextBool() ? 'course_${random.nextInt(10)}' : null,
        syllabusId: random.nextBool() ? 'syllabus_${random.nextInt(10)}' : null,
        amount: amount,
        currency: 'USD',
        description: 'Payment for ${[
          'Course Syllabus',
          'Lab Manual',
          'Study Materials',
          'Course Fee'
        ][random.nextInt(4)]}',
        preferredMethod:
            PaymentMethod.values[random.nextInt(PaymentMethod.values.length)],
        dueDate: dueDate,
        isPaid: random.nextBool(),
        createdAt: createdAt,
        updatedAt: createdAt,
      ));
    }

    _cachedPaymentRequests!.addAll(sampleRequests);
    await _savePaymentRequests();
  }

  void clearCache() {
    _cachedBalance = null;
    _cachedTransactions = null;
    _cachedPaymentRequests = null;
  }

  // =============================================================================
  // SYNC-RELATED METHODS
  // =============================================================================

  /// Create a new transaction with sync support
  Future<String> createTransactionWithSync(Transaction transaction) async {
    debugPrint(
        '🔄 FinanceService: Creating transaction with sync - ${transaction.description}');

    try {
      final transactionId =
          await syncService.createTransactionWithSync(transaction);
      debugPrint(
          '✅ FinanceService: Transaction created with sync tracking - $transactionId');

      // Update local balance if transaction is completed
      if (transaction.status == TransactionStatus.completed) {
        await _updateBalanceFromTransaction(transaction);
      }

      // Clear cache to force reload
      _cachedTransactions = null;

      // 🚀 IMMEDIATELY TRIGGER SYNC TO SERVER (don't wait for background)
      debugPrint('🚀 FinanceService: Triggering immediate sync to server...');
      _triggerImmediateSync(transactionId);

      return transactionId;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed to create transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Trigger immediate sync in background (don't await - fire and forget)
  void _triggerImmediateSync(String transactionId) async {
    try {
      debugPrint(
          '🔥 [IMMEDIATE SYNC] Starting sync for transaction: $transactionId');
      final result = await syncService.syncTransactionToServer(transactionId);

      if (result.success) {
        debugPrint(
            '✅ [IMMEDIATE SYNC] Successfully synced transaction: $transactionId');
      } else {
        debugPrint(
            '❌ [IMMEDIATE SYNC] Failed to sync transaction: $transactionId - ${result.error}');
      }
    } catch (e) {
      debugPrint('❌ [IMMEDIATE SYNC] Error during sync: $e');
      // Don't rethrow - this is fire-and-forget background sync
    }
  }

  /// Update transaction with sync support
  Future<void> updateTransactionWithSync(Transaction transaction) async {
    debugPrint(
        '🔄 FinanceService: Updating transaction with sync - ${transaction.id}');

    try {
      // Get old transaction for balance adjustment
      final oldTransaction =
          await syncService.getTransactionById(transaction.id);

      await syncService.updateTransactionWithSync(transaction);
      debugPrint(
          '✅ FinanceService: Transaction updated with sync tracking - ${transaction.id}');

      // Update balance if status changed
      if (oldTransaction != null) {
        if (oldTransaction.status != TransactionStatus.completed &&
            transaction.status == TransactionStatus.completed) {
          await _updateBalanceFromTransaction(transaction);
        } else if (oldTransaction.status == TransactionStatus.completed &&
            transaction.status != TransactionStatus.completed) {
          await _reverseBalanceFromTransaction(oldTransaction);
        }
      }

      // Clear cache to force reload
      _cachedTransactions = null;

      // 🚀 IMMEDIATELY TRIGGER SYNC TO SERVER
      debugPrint(
          '🚀 FinanceService: Triggering immediate sync after update...');
      _triggerImmediateSync(transaction.id);
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed to update transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Delete transaction with sync support
  Future<void> deleteTransactionWithSync(String transactionId) async {
    debugPrint(
        '🔄 FinanceService: Deleting transaction with sync - $transactionId');

    try {
      // Get transaction for balance reversal
      final transaction = await syncService.getTransactionById(transactionId);
      if (transaction != null &&
          transaction.status == TransactionStatus.completed) {
        await _reverseBalanceFromTransaction(transaction);
      }

      await syncService.deleteTransactionWithSync(transactionId);
      debugPrint(
          '✅ FinanceService: Transaction deleted with sync tracking - $transactionId');

      // Clear cache to force reload
      _cachedTransactions = null;

      // 🚀 IMMEDIATELY TRIGGER SYNC TO SERVER
      debugPrint(
          '🚀 FinanceService: Triggering immediate sync after delete...');
      _triggerImmediateSync(transactionId);
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed to delete transaction with sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get transactions with sync status information
  Future<List<Map<String, dynamic>>> getTransactionsWithSyncStatus(
      String teacherId) async {
    debugPrint(
        '🔍 FinanceService: Getting transactions with sync status for teacher $teacherId');

    try {
      final results =
          await syncService.getTransactionsWithSyncStatus(teacherId);
      debugPrint(
          '📊 FinanceService: Found ${results.length} transactions with sync data');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed to get transactions with sync status - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync all pending transactions for a teacher
  Future<Map<String, SyncResult>> syncAllPendingTransactions() async {
    debugPrint(
        '🔄 FinanceService: Starting bulk sync of all pending transactions');

    try {
      final results = await syncService.syncAllPendingTransactions();

      debugPrint(
          '📊 FinanceService: Sync completed for ${results.length} transactions');

      // Log detailed results
      int successful = 0, conflicts = 0, errors = 0;
      results.forEach((transactionId, result) {
        if (result.success) {
          successful++;
          debugPrint('✅ FinanceService: Sync success for $transactionId');
        } else if (result.conflictData != null) {
          conflicts++;
          debugPrint('⚠️ FinanceService: Conflict detected for $transactionId');
        } else {
          errors++;
          debugPrint(
              '❌ FinanceService: Sync error for $transactionId - ${result.error}');
        }
      });

      debugPrint(
          '📋 FinanceService: Sync summary - Success: $successful, Conflicts: $conflicts, Errors: $errors');
      return results;
    } catch (e, stackTrace) {
      debugPrint('❌ FinanceService: Failed bulk sync - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Force sync all transactions for a teacher
  Future<Map<String, SyncResult>> forceSyncTeacherTransactions(
      String teacherId) async {
    debugPrint(
        '🔄 FinanceService: Force syncing all transactions for teacher $teacherId');

    try {
      final results = await syncService.forceSyncTeacherTransactions(teacherId);
      debugPrint(
          '✅ FinanceService: Force sync completed for teacher $teacherId');
      return results;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed force sync for teacher $teacherId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get sync statistics
  Future<Map<String, int>> getSyncStatistics() async {
    debugPrint('📊 FinanceService: Getting sync statistics');

    try {
      final stats = await syncService.getSyncStats();
      debugPrint(
          '📊 FinanceService: Sync stats - Total: ${stats['total']}, Pending: ${stats['pending']}, Synced: ${stats['synced']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');
      return stats;
    } catch (e, stackTrace) {
      debugPrint('❌ FinanceService: Failed to get sync statistics - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get transactions that have conflicts
  Future<List<Map<String, dynamic>>> getConflictedTransactions() async {
    debugPrint('⚠️ FinanceService: Getting transactions with conflicts');

    try {
      final conflicted = await syncService.getConflictedEntities();
      debugPrint(
          '⚠️ FinanceService: Found ${conflicted.length} transactions with conflicts');

      // Log each conflicted transaction
      for (final transaction in conflicted) {
        debugPrint(
            '⚠️ FinanceService: Conflict in transaction ${transaction['id']} - ${transaction['description']}');
      }

      return conflicted;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed to get conflicted transactions - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific transaction to server
  Future<SyncResult> syncTransactionToServer(String transactionId) async {
    debugPrint(
        '🚀 FinanceService: Manually syncing transaction $transactionId to server');

    try {
      final result = await syncService.syncTransactionToServer(transactionId);

      if (result.success) {
        debugPrint(
            '✅ FinanceService: Manual sync to server successful for $transactionId');
      } else if (result.conflictData != null) {
        debugPrint(
            '⚠️ FinanceService: Manual sync to server detected conflict for $transactionId');
      } else {
        debugPrint(
            '❌ FinanceService: Manual sync to server failed for $transactionId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed manual sync to server for $transactionId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sync a specific transaction from server
  Future<SyncResult> syncTransactionFromServer(String transactionId,
      {String? serverId}) async {
    debugPrint(
        '📥 FinanceService: Manually syncing transaction $transactionId from server');

    try {
      final result = await syncService.syncTransactionFromServer(transactionId,
          serverId: serverId);

      if (result.success) {
        debugPrint(
            '✅ FinanceService: Manual sync from server successful for $transactionId');
      } else if (result.conflictData != null) {
        debugPrint(
            '⚠️ FinanceService: Manual sync from server detected conflict for $transactionId');
      } else {
        debugPrint(
            '❌ FinanceService: Manual sync from server failed for $transactionId - ${result.error}');
      }

      return result;
    } catch (e, stackTrace) {
      debugPrint(
          '❌ FinanceService: Failed manual sync from server for $transactionId - $e');
      debugPrint('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Initialize sync system (call this on app startup)
  Future<void> initializeSync() async {
    debugPrint('🚀 FinanceService: Initializing sync system');

    try {
      // Get initial sync statistics
      final stats = await getSyncStatistics();
      debugPrint(
          '📊 FinanceService: Initial sync state - Pending: ${stats['pending']}, Conflicts: ${stats['conflicts']}, Errors: ${stats['errors']}');

      // If there are pending items, log them
      if ((stats['pending'] ?? 0) > 0) {
        debugPrint(
            '⏳ FinanceService: Found ${stats['pending']} transactions pending sync');
      }

      // If there are conflicts, log them
      if ((stats['conflicts'] ?? 0) > 0) {
        debugPrint(
            '⚠️ FinanceService: Found ${stats['conflicts']} transactions with conflicts requiring attention');
      }

      debugPrint('✅ FinanceService: Sync system initialized successfully');
    } catch (e, stackTrace) {
      debugPrint('❌ FinanceService: Failed to initialize sync system - $e');
      debugPrint('Stack trace: $stackTrace');
      // Don't rethrow - sync initialization failure shouldn't crash the app
    }
  }
}
