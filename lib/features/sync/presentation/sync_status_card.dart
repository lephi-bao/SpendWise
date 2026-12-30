import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import 'sync_providers.dart';

class SyncStatusCard extends ConsumerWidget {
  const SyncStatusCard({super.key});

  String _formatDateTime(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(dt.day)}/${two(dt.month)}/${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final syncState = ref.watch(syncControllerProvider);
    final theme = Theme.of(context);

    if (user == null) {
      return const SizedBox.shrink();
    }

    final statusText = syncState.isSyncing
        ? 'Đang đồng bộ dữ liệu...'
        : syncState.lastSyncedAt != null
        ? 'Đồng bộ gần nhất: ${_formatDateTime(syncState.lastSyncedAt!)}'
        : 'Chưa đồng bộ trong phiên này';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundImage: user.photoURL != null
                      ? NetworkImage(user.photoURL!)
                      : null,
                  child: user.photoURL == null
                      ? const Icon(Icons.person_outline)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName?.isNotEmpty == true
                            ? user.displayName!
                            : (user.email ?? 'Tài khoản SpendWise'),
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        statusText,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (syncState.lastResult != null && !syncState.isSyncing) ...[
              const SizedBox(height: 8),
              Text(
                'Đã đẩy: ${syncState.lastResult!.pushedCount} • Đã tải về: ${syncState.lastResult!.pulledCount}',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (syncState.errorMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                syncState.errorMessage!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: syncState.isSyncing
                        ? null
                        : () => ref
                              .read(syncControllerProvider.notifier)
                              .syncNow(),
                    icon: syncState.isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.sync_rounded),
                    label: Text(
                      syncState.isSyncing ? 'Đang đồng bộ' : 'Đồng bộ ngay',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: syncState.isSyncing
                      ? null
                      : () => ref.read(authServiceProvider).signOut(),
                  child: const Text('Đăng xuất'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
