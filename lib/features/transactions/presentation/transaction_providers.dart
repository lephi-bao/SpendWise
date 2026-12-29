import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_model.dart';

final transactionRepositoryProvider = FutureProvider<TransactionRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return TransactionRepository(db);
});

final transactionsListProvider = FutureProvider<List<TransactionWithCategory>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  final repo = await ref.watch(transactionRepositoryProvider.future);
  return repo.getTransactionsWithCategory(userId);
});
