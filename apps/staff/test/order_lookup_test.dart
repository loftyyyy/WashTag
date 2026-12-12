import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/services/order_service.dart';

const _token = 'abcdef0123456789abcdef0123456789';

void main() {
  late FakeFirebaseFirestore db;
  late OrderService service;

  setUp(() async {
    db = FakeFirebaseFirestore();
    service = OrderService(firestore: db);
    await db.collection('orders').doc('order-1').set({
      'orderNumber': 1001,
      'customerName': 'Maria Santos',
      'trackingToken': _token,
      'status': 'received',
    });
    await db.collection('orders').doc('order-2').set({
      'orderNumber': 1002,
      'customerName': 'Juan Cruz',
      'trackingToken': 'ffffffffffffffffffffffffffffffff',
      'status': 'claimed',
    });
  });

  test('returns the order matching the tracking token', () async {
    final order = await service.findByTrackingToken(_token.toUpperCase());
    expect(order, isNotNull);
    expect(order!.id, 'order-1');
    expect(order.orderNumber, 1001);
  });

  test('returns null when no order matches', () async {
    final order = await service.findByTrackingToken(
      '11111111111111111111111111111111',
    );
    expect(order, isNull);
  });

  test('returns null for a malformed token without querying', () async {
    expect(await service.findByTrackingToken('not-a-token'), isNull);
    expect(await service.findByTrackingToken(''), isNull);
    expect(await service.findByTrackingToken('https://washtag.app/t/abc'), isNull);
  });
}
