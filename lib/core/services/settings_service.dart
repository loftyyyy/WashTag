import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/shop_settings.dart';
import 'auth_provider.dart';

class SettingsService {
  SettingsService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> get _shop =>
      _db.collection('settings').doc('shop');

  Stream<ShopSettings> watchShop() =>
      _shop.snapshots().map(ShopSettings.fromDoc);

  Future<ShopSettings> getShop() async =>
      ShopSettings.fromDoc(await _shop.get());

  /// Keeps the public, read-only shop card in sync with private settings.
  Future<void> saveShop(ShopSettings settings) async {
    final batch = _db.batch()
      ..set(_shop, settings.toMap())
      ..set(_db.collection('public').doc('shop'), {
        'shopName': settings.shopName,
        'shopPhone': settings.shopPhone,
      });
    await batch.commit();
  }

  Stream<Map<String, dynamic>?> watchPublicShop() => _db
      .collection('public')
      .doc('shop')
      .snapshots()
      .map((doc) => doc.data());
}

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._service, this._auth) {
    _auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final SettingsService _service;
  final AuthProvider _auth;
  StreamSubscription<ShopSettings>? _sub;

  ShopSettings? shop;
  bool loading = false;
  String? error;
  bool _wasStaff = false;

  ShopSettings get settings => shop ?? ShopSettings.defaults;

  void _onAuthChanged() {
    final staff = _auth.isSignedIn;
    if (staff == _wasStaff) return;
    _wasStaff = staff;
    _sub?.cancel();
    _sub = null;
    if (!staff) {
      shop = null;
      loading = false;
      error = null;
      notifyListeners();
      return;
    }
    loading = true;
    error = null;
    notifyListeners();
    _sub = _service.watchShop().listen(
      (value) {
        shop = value;
        loading = false;
        error = null;
        notifyListeners();
      },
      onError: (Object err) {
        loading = false;
        error = 'Could not load shop settings.';
        notifyListeners();
      },
    );
  }

  Future<void> save(ShopSettings value) async {
    await _service.saveShop(value);
    shop = value;
    notifyListeners();
  }

  Future<void> reload() async {
    shop = await _service.getShop();
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    _sub?.cancel();
    super.dispose();
  }
}
