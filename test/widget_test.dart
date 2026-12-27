import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/app.dart';

void main() {
  testWidgets('SpendWise renders 4 navigation tabs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SpendWiseApp()));
    await tester.pumpAndSettle();

    expect(find.text('Tổng quan'), findsWidgets);
    expect(find.text('Giao dịch'), findsOneWidget);
    expect(find.text('Ngân sách'), findsOneWidget);
    expect(find.text('Thống kê'), findsOneWidget);
  });
}
