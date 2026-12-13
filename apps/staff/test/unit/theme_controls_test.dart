import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/app/theme.dart';

void main() {
  final theme = buildAppTheme();

  Color? background(ButtonStyle? style, Set<WidgetState> states) =>
      style?.backgroundColor?.resolve(states);

  Color? foreground(ButtonStyle? style, Set<WidgetState> states) =>
      style?.foregroundColor?.resolve(states);

  test('primary buttons use rest and hover fills', () {
    final style = theme.filledButtonTheme.style;
    expect(background(style, const {}), AppColors.primaryAction);
    expect(
      background(style, const {WidgetState.hovered}),
      AppColors.primaryActionHover,
    );
    expect(foreground(style, const {}), Colors.white);
  });

  test('outlined buttons use matching border and hover fill', () {
    final style = theme.outlinedButtonTheme.style;
    expect(background(style, const {}), AppColors.surface);
    expect(
      background(style, const {WidgetState.hovered}),
      AppColors.secondaryHover,
    );
    expect(
      style?.side?.resolve(const {}),
      const BorderSide(color: AppColors.secondaryBorder),
    );
    expect(foreground(style, const {}), AppColors.primaryAction);
  });

  test('text buttons use primary text and hover tint', () {
    final style = theme.textButtonTheme.style;
    expect(background(style, const {}), Colors.transparent);
    expect(
      background(style, const {WidgetState.hovered}),
      AppColors.secondaryHover,
    );
    expect(foreground(style, const {}), AppColors.primaryAction);
  });

  test('destructive controls use destructive tokens', () {
    final text = AppButtonStyles.destructiveText(theme.textTheme);
    expect(foreground(text, const {}), AppColors.destructive);
    expect(
      background(text, const {WidgetState.hovered}),
      AppColors.destructiveHover,
    );

    final icon = AppButtonStyles.destructiveIcon();
    expect(foreground(icon, const {}), AppColors.destructive);
    expect(
      background(icon, const {WidgetState.hovered}),
      AppColors.destructiveHover,
    );
  });

  test('header icon buttons use white rest and distinct hover fills', () {
    final header = AppButtonStyles.headerIcon();
    expect(background(header, const {}), AppColors.surface);
    expect(foreground(header, const {}), AppColors.headerIcon);
    expect(
      background(header, const {WidgetState.hovered}),
      AppColors.headerIconHover,
    );
    expect(
      foreground(header, const {WidgetState.hovered}),
      AppColors.primaryAction,
    );

    final scan = AppButtonStyles.headerIcon(scan: true);
    expect(
      background(scan, const {WidgetState.hovered}),
      AppColors.secondaryHover,
    );
  });
}
