import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/widgets/app_widgets.dart';

void main() {
  testWidgets('quantity stepper buttons expose tooltips and semantic labels', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: Scaffold(
            body: QuantityStepper(value: 2, onChanged: (_) {}),
          ),
        ),
      );

      expect(find.byTooltip('Decrease quantity'), findsOneWidget);
      expect(find.byTooltip('Increase quantity'), findsOneWidget);
      expect(find.bySemanticsLabel('Decrease quantity'), findsOneWidget);
      expect(find.bySemanticsLabel('Increase quantity'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('stock bar announces low state and percentage', (tester) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: StockBar(fraction: 0.2, low: true),
          ),
        ),
      );

      final low = tester.getSemantics(find.bySemanticsLabel('Low stock'));
      expect(low.label, 'Low stock');
      expect(low.value, '20%');

      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: const Scaffold(
            body: StockBar(fraction: 0.8, low: false),
          ),
        ),
      );

      final normal = tester.getSemantics(find.bySemanticsLabel('Stock level'));
      expect(normal.label, 'Stock level');
      expect(normal.value, '80%');
    } finally {
      handle.dispose();
    }
  });
}
