import 'package:intl/intl.dart';

String formatPeso(num amount) {
  if (amount % 1 == 0) return '₱${amount.round()}';
  return '₱${amount.toStringAsFixed(2)}';
}

String formatWeight(double kg) {
  final rounded = kg.toStringAsFixed(1);
  return rounded.endsWith('.0')
      ? rounded.substring(0, rounded.length - 2)
      : rounded;
}

String formatLoads(int loads) => '$loads load${loads == 1 ? '' : 's'}';

String formatDateTime(DateTime dateTime) =>
    DateFormat('MMM d, h:mm a').format(dateTime);
