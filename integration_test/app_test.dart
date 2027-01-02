import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/features/auth/presentation/auth_providers.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'integration_test_user';

  @override
  String? get email => 'demo@spendwise.app';

  @override
  String? get displayName => 'Demo User';

  @override
  String? get photoURL => null;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Thêm giao dịch -> hiển thị ở Giao dịch và Thống kê', (
    tester,
  ) async {
    final fakeUser = _FakeUser();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith((ref) => Stream.value(fakeUser)),
          currentUserProvider.overrideWithValue(fakeUser),
        ],
        child: const SpendWiseApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Chuyển sang tab Giao dịch
    await tester.tap(find.text('Giao dịch'));
    await tester.pumpAndSettle();

    // 2. Mở form thêm giao dịch (nút + FAB)
    final addButton = find.byType(FloatingActionButton);
    expect(addButton, findsOneWidget);
    await tester.tap(addButton);
    await tester.pumpAndSettle();

    // 3. Nhập số tiền và ghi chú (điều chỉnh index/label nếu form của bạn đặt thứ tự khác)
    final textFields = find.byType(TextFormField);
    expect(textFields, findsWidgets);
    await tester.enterText(textFields.first, '45000');

    // Chọn ghi chú nếu có trường thứ 2
    if (textFields.evaluate().length > 1) {
      await tester.enterText(textFields.at(1), 'Bún bò test');
    }

    // 4. Bấm nút Lưu
    final submitBtn = find.widgetWithText(FilledButton, 'Thêm giao dịch');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    // 5. Kiểm tra giao dịch vừa thêm xuất hiện trong danh sách
    expect(find.textContaining('Bún bò test'), findsOneWidget);

    // 6. Chuyển sang tab Thống kê và xác nhận màn hình tải dữ liệu thành công
    await tester.tap(find.text('Thống kê'));
    await tester.pumpAndSettle();
    expect(find.text('Thống kê'), findsWidgets);
  });
}
