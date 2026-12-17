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

  test('outlined and text buttons use staff secondary tokens', () {
    final theme = buildAppTheme();
    final outlined = theme.outlinedButtonTheme.style;
    expect(outlined?.backgroundColor?.resolve(const {}), AppColors.surface);
    expect(
      outlined?.backgroundColor?.resolve(const {WidgetState.hovered}),
      AppColors.secondaryHover,
    );
    expect(
      outlined?.foregroundColor?.resolve(const {}),
      AppColors.primaryAction,
    );
    expect(outlined?.side?.resolve(const {})?.color, AppColors.secondaryBorder);

    final text = theme.textButtonTheme.style;
    expect(text?.foregroundColor?.resolve(const {}), AppColors.primaryAction);
    expect(
      text?.backgroundColor?.resolve(const {WidgetState.hovered}),
      AppColors.secondaryHover,
    );
  });

  test('customer theme shares staff typography and surface tokens', () {
    final theme = buildAppTheme();
    expect(theme.textTheme.titleLarge?.fontFamily, 'Manrope');
    expect(theme.textTheme.bodyMedium?.fontFamily, 'HankenGrotesk');
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF7FAFA));
    expect(theme.appBarTheme.backgroundColor, const Color(0xFFF7FAFA));
    expect(theme.dividerTheme.color, const Color(0xFFD9E6E8));
  });
}
