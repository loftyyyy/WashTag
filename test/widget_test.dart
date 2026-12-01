import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/widgets/app_widgets.dart';

void main() {
  testWidgets('shared pill renders its label', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: const Scaffold(body: AppPill('Final price')),
      ),
    );
    expect(find.text('Final price'), findsOneWidget);
  });
}
