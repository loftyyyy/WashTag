import 'package:flutter/material.dart';

import '../models/order.dart';

/// Every order status transition needs an explicit confirm tap.
Future<bool> confirmStatusChange(
  BuildContext context, {
  required WashOrder order,
  required OrderStatus status,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text('Move order #${order.orderNumber} to ${status.shortLabel}?'),
      content: Text(
        'This changes the customer tracking screen from '
        '${order.status.shortLabel} to ${status.shortLabel}. '
        'Confirm only when the laundry has reached this stage.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text('Move to ${status.shortLabel}'),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
