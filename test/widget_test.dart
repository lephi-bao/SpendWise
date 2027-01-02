import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendwise/app.dart';
import 'package:spendwise/features/auth/presentation/auth_providers.dart';

class _FakeUser extends Fake implements User {
  @override
  String get uid => 'test_user_1';

  @override
  String? get email => 'test@spendwise.app';

  @override
  String? get displayName => 'Test User';

  @override
  String? get photoURL => null;
}

void main() {
  testWidgets('SpendWise renders 4 navigation tabs', (tester) async {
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

    expect(find.text('Tổng quan'), findsWidgets);
    expect(find.text('Giao dịch'), findsOneWidget);
    expect(find.text('Ngân sách'), findsOneWidget);
    expect(find.text('Thống kê'), findsOneWidget);
  });
}
