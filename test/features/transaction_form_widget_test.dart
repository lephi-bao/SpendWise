import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:spendwise/features/categories/domain/category_model.dart';
import 'package:spendwise/features/categories/presentation/category_providers.dart';
import 'package:spendwise/features/transactions/presentation/transaction_form_sheet.dart';

void main() {
  testWidgets(
    'Form giao dịch báo lỗi khi để trống số tiền hoặc nhập <= 0 và chưa chọn danh mục',
    (tester) async {
      final mockCategories = [
        CategoryModel(
          userId: 'u1',
          id: 'cat_food',
          name: 'Ăn uống',
          type: 'expense',
          icon: 'restaurant',
          colorHex: '#EF5350',
          updatedAt: DateTime(2026, 12, 1).millisecondsSinceEpoch,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeCategoriesByTypeProvider('expense')
                .overrideWith((ref) async => mockCategories),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => showTransactionFormSheet(context),
                  child: const Text('Mở form'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở form'));
      await tester.pumpAndSettle();

      // Bấm submit khi để trống cả số tiền lẫn danh mục
      await tester.tap(find.text('Thêm giao dịch'));
      await tester.pumpAndSettle();

      expect(find.text('Vui lòng nhập số tiền'), findsOneWidget);
      expect(find.text('Vui lòng chọn danh mục'), findsOneWidget);

      // Nhập số tiền = 0
      await tester.enterText(find.byType(TextFormField).first, '0');
      await tester.tap(find.text('Thêm giao dịch'));
      await tester.pumpAndSettle();

      expect(find.text('Số tiền phải lớn hơn 0'), findsOneWidget);
    },
  );
}
