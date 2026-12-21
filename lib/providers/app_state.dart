import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/dummy_watches.dart';
import '../models/watch.dart';
import '../services/auth_service.dart';

/// Single source of truth for catalog, cart, wishlist, orders and the
/// seller marketplace. Local-first (SharedPreferences) with best-effort
/// Cloud Firestore sync when Firebase is configured and a user is signed in.
class AppState extends ChangeNotifier {
  final AuthService auth;
  AppState(this.auth);

  final List<WatchProduct> _community = [];
  final Map<String, int> _cart = {}; // productId -> qty
  final Set<String> _wishlist = {};
  final List<OrderRecord> _orders = [];
  SellerProfile? _sellerProfile;
  String _promoCode = '';

  bool _loaded = false;
  bool get loaded => _loaded;

  // ---------------- catalog ----------------
  List<WatchProduct> get catalog => [...houseCatalog, ..._community];
  List<WatchProduct> get communityListings => List.unmodifiable(_community);
  List<WatchProduct> get featured =>
      catalog.where((w) => w.isFeatured).toList();
  List<WatchProduct> get newArrivals => catalog.where((w) => w.isNew).toList();

  WatchProduct? byId(String id) {
    for (final w in catalog) {
      if (w.id == id) return w;
    }
    return null;
  }

  List<WatchProduct> myListings(String uid) =>
      _community.where((w) => w.sellerId == uid).toList();

  // ---------------- cart ----------------
  Map<String, int> get cart => Map.unmodifiable(_cart);
  int get cartCount => _cart.values.fold(0, (a, b) => a + b);

  List<CartItem> get cartItems => _cart.entries
      .map((e) {
        final p = byId(e.key);
        return p == null ? null : CartItem(product: p, quantity: e.value);
      })
      .whereType<CartItem>()
      .toList();

  double get cartSubtotal =>
      cartItems.fold(0.0, (acc, item) => acc + item.total);
  // Free delivery above Rs 5,000; flat Rs 199 otherwise.
  double get shippingFee => cartSubtotal == 0
      ? 0
      : cartSubtotal > 5000
          ? 0
          : 199;
  double get promoDiscount =>
      _promoCode.toUpperCase() == 'LAMHA10' ? cartSubtotal * 0.10 : 0;
  String get promoCode => _promoCode;
  double get cartTotal => cartSubtotal + shippingFee - promoDiscount;

  void addToCart(String id, {int qty = 1}) {
    _cart[id] = (_cart[id] ?? 0) + qty;
    _persist();
    notifyListeners();
  }

  void setCartQty(String id, int qty) {
    if (qty <= 0) {
      _cart.remove(id);
    } else {
      _cart[id] = qty;
    }
    _persist();
    notifyListeners();
  }

  void removeFromCart(String id) => setCartQty(id, 0);

  bool applyPromo(String code) {
    final valid = code.toUpperCase() == 'LAMHA10';
    _promoCode = valid ? code : '';
    notifyListeners();
    return valid;
  }

  // ---------------- wishlist ----------------
  Set<String> get wishlist => Set.unmodifiable(_wishlist);
  bool isWished(String id) => _wishlist.contains(id);

  void toggleWishlist(String id) {
    if (!_wishlist.remove(id)) _wishlist.add(id);
    _persist();
    notifyListeners();
  }

  // ---------------- orders ----------------
  List<OrderRecord> get orders => List.unmodifiable(_orders.reversed);

  Future<OrderRecord> placeOrder({
    required String address,
    required String paymentMethod,
  }) async {
    final order = OrderRecord(
      id: 'CV${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      placedAt: DateTime.now(),
      items: cartItems
          .map((ci) => {'product': ci.product.toMap(), 'qty': ci.quantity})
          .toList(),
      subtotal: cartSubtotal,
      shipping: shippingFee,
      discount: promoDiscount,
      total: cartTotal,
      address: address,
      paymentMethod: paymentMethod,
    );
    _orders.add(order);
    _cart.clear();
    _promoCode = '';
    await _persist();
    _syncOrder(order);
    notifyListeners();
    return order;
  }

  void _syncOrder(OrderRecord order) {
    final uid = auth.user?.uid;
    if (!auth.firebaseReady || uid == null) return;
    FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('orders')
        .doc(order.id)
        .set(order.toMap())
        .catchError((e) => debugPrint('order sync failed: $e'));
  }

  // ---------------- seller ----------------
  SellerProfile? get sellerProfile => _sellerProfile;
  bool get isSeller => _sellerProfile != null;

  Future<void> becomeSeller(String shopName, String tagline) async {
    _sellerProfile = SellerProfile(
        shopName: shopName, tagline: tagline, since: DateTime.now());
    await _persist();
    final uid = auth.user?.uid;
    if (auth.firebaseReady && uid != null) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'isSeller': true, 'shop': _sellerProfile!.toMap()},
              SetOptions(merge: true))
          .catchError((e) => debugPrint('seller sync failed: $e'));
    }
    notifyListeners();
  }

  Future<void> addListing(WatchProduct product) async {
    _community.insert(0, product);
    await _persist();
    if (auth.firebaseReady) {
      FirebaseFirestore.instance
          .collection('listings')
          .doc(product.id)
          .set(product.toMap())
          .catchError((e) => debugPrint('listing sync failed: $e'));
    }
    notifyListeners();
  }

  Future<void> removeListing(String id) async {
    _community.removeWhere((w) => w.id == id);
    _cart.remove(id);
    _wishlist.remove(id);
    await _persist();
    if (auth.firebaseReady) {
      FirebaseFirestore.instance
          .collection('listings')
          .doc(id)
          .delete()
          .catchError((e) => debugPrint('listing delete failed: $e'));
    }
    notifyListeners();
  }

  // ---------------- load / persist ----------------
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final cartJson = prefs.getString('cv_cart');
      if (cartJson != null) {
        (jsonDecode(cartJson) as Map<String, dynamic>)
            .forEach((k, v) => _cart[k] = v as int);
      }
      _wishlist.addAll(prefs.getStringList('cv_wishlist') ?? []);
      final ordersJson = prefs.getString('cv_orders');
      if (ordersJson != null) {
        for (final m in jsonDecode(ordersJson) as List) {
          _orders.add(OrderRecord.fromMap(Map<String, dynamic>.from(m)));
        }
      }
      final sellerJson = prefs.getString('cv_seller');
      if (sellerJson != null) {
        _sellerProfile = SellerProfile.fromMap(
            Map<String, dynamic>.from(jsonDecode(sellerJson)));
      }
      final listingsJson = prefs.getString('cv_listings');
      if (listingsJson != null) {
        for (final m in jsonDecode(listingsJson) as List) {
          _community.add(WatchProduct.fromMap(Map<String, dynamic>.from(m)));
        }
      }
    } catch (e) {
      debugPrint('state restore failed: $e');
    }

    // Pull community listings from Firestore so users see each other's
    // watches. Local copies win on id conflicts.
    if (auth.firebaseReady) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('listings')
            .limit(100)
            .get();
        for (final doc in snap.docs) {
          if (_community.every((w) => w.id != doc.id)) {
            _community.add(WatchProduct.fromMap(doc.data()));
          }
        }
      } catch (e) {
        debugPrint('listings fetch failed: $e');
      }
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cv_cart', jsonEncode(_cart));
    await prefs.setStringList('cv_wishlist', _wishlist.toList());
    await prefs.setString(
        'cv_orders', jsonEncode(_orders.map((o) => o.toMap()).toList()));
    if (_sellerProfile != null) {
      await prefs.setString('cv_seller', jsonEncode(_sellerProfile!.toMap()));
    }
    await prefs.setString(
        'cv_listings',
        jsonEncode(_community
            .where((w) => w.sellerId == auth.user?.uid)
            .map((w) => w.toMap())
            .toList()));
  }
}

