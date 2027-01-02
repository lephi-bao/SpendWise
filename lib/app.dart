import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/notifications/notification_service.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'features/budgets/presentation/budget_providers.dart';
import 'features/categories/presentation/category_providers.dart';
import 'features/sync/presentation/sync_providers.dart';
import 'features/transactions/presentation/transaction_providers.dart';

class SpendWiseApp extends ConsumerWidget {
  const SpendWiseApp({super.key});

  void _invalidateAccountState(WidgetRef ref) {
    ref.invalidate(syncControllerProvider);
    ref.invalidate(selectedMonthProvider);
    ref.invalidate(activeCategoriesProvider);
    ref.invalidate(transactionsListProvider);
    ref.invalidate(budgetProgressProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<User?>>(authStateProvider, (prev, next) {
      final prevUser = prev?.value;
      final nextUser = next.value;

      // Quy tắc 7: Đăng xuất -> dọn toàn bộ state của tài khoản cũ
      if (prevUser != null && nextUser == null) {
        _invalidateAccountState(ref);
        return;
      }

      if (nextUser == null || Firebase.apps.isEmpty) return;

      final isAccountSwitch = prevUser != null && prevUser.uid != nextUser.uid;
      if (isAccountSwitch) {
        _invalidateAccountState(ref);
        if (!kIsWeb) {
          unawaited(NotificationService.instance.cancelAll());
        }
      }

      final syncNotifier = ref.read(syncControllerProvider.notifier);
      final isFreshSignIn = prev != null && !prev.isLoading && prevUser == null;

      if (isFreshSignIn || isAccountSwitch) {
        unawaited(syncNotifier.syncNow());
        if (!kIsWeb) {
          unawaited(
            NotificationService.instance.scheduleDailyReminder().catchError(
              (Object e) => debugPrint('Lỗi đặt lại lịch nhắc: $e'),
            ),
          );
        }
      } else if (prevUser?.uid != nextUser.uid) {
        // Mở lại app khi đã có phiên đăng nhập -> chỉ nạp mốc sync, không tự gọi mạng
        unawaited(syncNotifier.loadLastSyncedAt(nextUser.uid));
      }
    });

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'SpendWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
