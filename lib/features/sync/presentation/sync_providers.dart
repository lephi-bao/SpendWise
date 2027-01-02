import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../budgets/presentation/budget_providers.dart';
import '../../categories/presentation/category_providers.dart';
import '../../transactions/presentation/transaction_providers.dart';
import '../data/firestore_sync_service.dart';

final firestoreSyncServiceProvider = Provider<FirestoreSyncService>((ref) {
  return FirestoreSyncService();
});

class SyncState {
  const SyncState({
    this.isSyncing = false,
    this.lastSyncedAt,
    this.lastResult,
    this.errorMessage,
  });

  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final SyncResult? lastResult;
  final String? errorMessage;

  SyncState copyWith({
    bool? isSyncing,
    DateTime? lastSyncedAt,
    SyncResult? lastResult,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SyncState(
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      lastResult: lastResult ?? this.lastResult,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class SyncController extends Notifier<SyncState> {
  @override
  SyncState build() => const SyncState();

  /// Nạp mốc đồng bộ gần nhất từ SharedPreferences (chỉ ghi khi chưa có mốc mới hơn).
  Future<void> loadLastSyncedAt(String userId) async {
    final saved = await ref
        .read(firestoreSyncServiceProvider)
        .getLastSyncedAt(userId);
    if (!ref.mounted) return;
    if (saved != null && state.lastSyncedAt == null && !state.isSyncing) {
      state = state.copyWith(lastSyncedAt: saved);
    }
  }

  Future<void> syncNow() async {
    final user = ref.read(currentUserProvider);
    if (user == null || state.isSyncing) return;

    state = state.copyWith(isSyncing: true, clearError: true);
    try {
      final result = await ref
          .read(firestoreSyncServiceProvider)
          .syncAll(user.uid);
      if (!ref.mounted) return;
      if (result.pulledCount > 0 || result.pushedCount > 0) {
        ref.invalidate(activeCategoriesProvider);
        ref.invalidate(transactionsListProvider);
        ref.invalidate(budgetProgressProvider);
      }
      state = state.copyWith(
        isSyncing: false,
        lastSyncedAt: result.syncedAt,
        lastResult: result,
      );
    } catch (e) {
      if (!ref.mounted) return;
      state = state.copyWith(
        isSyncing: false,
        errorMessage: 'Đồng bộ thất bại: $e',
      );
    }
  }
}

final syncControllerProvider = NotifierProvider<SyncController, SyncState>(
  SyncController.new,
);
