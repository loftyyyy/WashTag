import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/features/inventory/item_details_screen.dart';

import '../helpers/fixtures.dart';

class _ItemErrorInventory extends InventoryService {
  _ItemErrorInventory() : super(firestore: FakeFirebaseFirestore());

  @override
  Stream<InventoryItem?> watchItem(String itemId) =>
      Stream.error(Exception('offline'));
}

Future<void> _pumpItemDetails(
  WidgetTester tester,
  InventoryService inventory,
) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/staff/inventory/detergent',
    routes: [
      GoRoute(
        path: '/staff/inventory/:id',
        builder: (context, state) =>
            ItemDetailsScreen(itemId: state.pathParameters['id']!),
      ),
    ],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthProvider>.value(value: mockAuth()),
        Provider<InventoryService>.value(value: inventory),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('item details shows a load error instead of not found', (
    tester,
  ) async {
    await _pumpItemDetails(tester, _ItemErrorInventory());

    expect(
      find.text('Could not load this item. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.text('Item not found.'), findsNothing);
  });

  testWidgets('missing item still shows item not found', (tester) async {
    await _pumpItemDetails(
      tester,
      InventoryService(firestore: FakeFirebaseFirestore()),
    );

    expect(find.text('Item not found.'), findsOneWidget);
  });
}
