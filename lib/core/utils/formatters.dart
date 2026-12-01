import 'package:intl/intl.dart';

/// Pesos without decimals unless the amount has a fractional part.
String formatPeso(num amount) {
  if (amount % 1 == 0) return '₱${amount.round()}';
  return '₱${amount.toStringAsFixed(2)}';
}

String formatWeight(double kg) {
  final rounded = kg.toStringAsFixed(1);
  return rounded.endsWith('.0') ? rounded.substring(0, rounded.length - 2) : rounded;
}

String formatLoads(int loads) => '$loads load${loads == 1 ? '' : 's'}';

String formatMl(double ml) {
  if (ml >= 1000) {
    final liters = ml / 1000;
    final text = liters.toStringAsFixed(liters % 1 == 0 ? 0 : 1);
    return '$text L';
  }
  return '${ml.round()} ml';
}

String formatDateTime(DateTime dateTime) =>
    DateFormat('MMM d, h:mm a').format(dateTime);

String formatShortDate(DateTime dateTime) =>
    DateFormat('MMM d').format(dateTime);

String formatTime(DateTime dateTime) => DateFormat('h:mm a').format(dateTime);

String formatDayLabel(DateTime dateTime) => DateFormat('EEE').format(dateTime);

String dateKey(DateTime dateTime) =>
    DateFormat('yyyy-MM-dd').format(dateTime);

String formatCsvDate(DateTime dateTime) =>
    DateFormat('yyyy-MM-dd HH:mm').format(dateTime);
