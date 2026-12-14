import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag_customer/app/theme.dart';

void main() {
  test('primary buttons use staff action colors', () {
    final style = buildAppTheme().filledButtonTheme.style;
    expect(style?.backgroundColor?.resolve(const {}), const Color(0xFF005C55));
    expect(
      style?.backgroundColor?.resolve(const {WidgetState.hovered}),
      const Color(0xFF0F766E),
    );
    expect(style?.foregroundColor?.resolve(const {}), Colors.white);
  });
}
