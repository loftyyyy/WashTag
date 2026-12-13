import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/widgets/app_widgets.dart';
import 'package:washtag/core/widgets/staff_scaffold.dart';

import '../helpers/fixtures.dart';

void main() {
  testWidgets('header actions keep spacing on a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final router = GoRouter(
      initialLocation: '/orders',
      routes: [
        GoRoute(
          path: '/orders',
          builder: (context, state) => StaffScaffold(
            title: 'Orders',
            actions: [
              IconButton(
                tooltip: 'Summary',
                onPressed: () {},
                icon: const Icon(AppIcons.barChart),
              ),
              AppHeaderActionButton(
                label: 'New order',
                icon: AppIcons.add,
                onPressed: () {},
              ),
            ],
            child: const SizedBox.shrink(),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [Provider<AuthProvider>.value(value: mockAuth(admin: true))],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Orders'), findsWidgets);
    expect(find.text('New order'), findsOneWidget);
  });
}
