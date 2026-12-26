import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/staff_service.dart';
import 'package:washtag/features/admin/add_staff_screen.dart';

import '../helpers/fixtures.dart';

class _FlakyAddStaffService extends StaffService {
  _FlakyAddStaffService(FakeFirebaseFirestore db) : super(firestore: db);

  int calls = 0;

  @override
  Future<void> addStaff({
    required String name,
    required String email,
    required UserRole role,
  }) async {
    calls++;
    if (calls == 1) {
      throw const StaffException('Could not reach staff directory.');
    }
    return super.addStaff(name: name, email: email, role: role);
  }
}

Future<void> _openAddStaff(
  WidgetTester tester,
  StaffService staff,
) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () => context.push('/admin/staff/new'),
            child: const Text('Open add staff'),
          ),
        ),
      ),
      GoRoute(
        path: '/admin/staff/new',
        builder: (context, state) => const AddStaffScreen(),
      ),
    ],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthProvider>.value(value: mockAuth(admin: true)),
        Provider<StaffService>.value(value: staff),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open add staff'));
  await tester.pumpAndSettle();
}

Finder _nameField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextFormField && widget.decoration?.hintText == 'Staff name',
);

Finder _emailField() => find.byWidgetPredicate(
  (widget) =>
      widget is TextFormField && widget.decoration?.hintText == 'name@gmail.com',
);

Finder _saveButton() => find.widgetWithText(FilledButton, 'Add staff');

void main() {
  testWidgets('add staff validates name and google email', (tester) async {
    await _openAddStaff(tester, StaffService(firestore: FakeFirebaseFirestore()));

    await tester.tap(_saveButton());
    await tester.pump();
    expect(find.text('Enter the name.'), findsOneWidget);
    expect(find.text('Enter a valid email.'), findsOneWidget);

    await tester.enterText(_nameField(), 'New Staff');
    await tester.enterText(_emailField(), 'not-an-email');
    await tester.tap(_saveButton());
    await tester.pump();
    expect(find.text('Enter the name.'), findsNothing);
    expect(find.text('Enter a valid email.'), findsOneWidget);
  });

  testWidgets('add staff normalizes email and saves the admin role', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await _openAddStaff(tester, StaffService(firestore: db));

    await tester.enterText(_nameField(), '  New Admin  ');
    await tester.enterText(_emailField(), 'New.Admin@WashTag.App ');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Admin'));
    await tester.pump();
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();

    expect(find.byType(AddStaffScreen), findsNothing);
    expect(find.text('Open add staff'), findsOneWidget);

    final doc = await db.doc('users/new.admin@washtag.app').get();
    expect(doc.exists, isTrue);
    final data = doc.data()!;
    expect(data['name'], 'New Admin');
    expect(data['email'], 'new.admin@washtag.app');
    expect(data['role'], 'admin');
    expect(data['active'], isTrue);
  });

  testWidgets('add staff shows an error and retries after a failure', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    final staff = _FlakyAddStaffService(db);
    await _openAddStaff(tester, staff);

    await tester.enterText(_nameField(), 'Retry Staff');
    await tester.enterText(_emailField(), 'retry@washtag.app');
    await tester.tap(_saveButton());
    await tester.pumpAndSettle();

    expect(staff.calls, 1);
    expect(find.text('Could not reach staff directory.'), findsOneWidget);
    expect(find.byType(AddStaffScreen), findsOneWidget);
    expect((await db.doc('users/retry@washtag.app').get()).exists, isFalse);

    await tester.tap(_saveButton());
    await tester.pumpAndSettle();

    expect(staff.calls, 2);
    expect(find.byType(AddStaffScreen), findsNothing);
    expect(find.text('Open add staff'), findsOneWidget);
    expect((await db.doc('users/retry@washtag.app').get()).exists, isTrue);
  });
}
