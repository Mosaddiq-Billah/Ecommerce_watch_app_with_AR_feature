import 'package:material_ui/material_ui.dart';

enum CaseShape { round, cushion, tonneau }

enum BezelType { smooth, fluted, dive, tachymeter }

enum IndexStyle { baton, roman, arabic, dots }

enum HandStyle { dauphine, sword, pencil }

enum StrapType { leather, metal, rubber, nato }

enum WatchCategory { luxury, sport, dive, classic, pilot, smart }

extension WatchCategoryX on WatchCategory {
  String get label => switch (this) {
        WatchCategory.luxury => 'Luxury',
        WatchCategory.sport => 'Sport',
        WatchCategory.dive => 'Dive',
        WatchCategory.classic => 'Classic',
        WatchCategory.pilot => 'Pilot',
        WatchCategory.smart => 'Smart',
      };

  IconData get icon => switch (this) {
        WatchCategory.luxury => Icons.diamond_outlined,
        WatchCategory.sport => Icons.timer_outlined,
        WatchCategory.dive => Icons.waves_outlined,
        WatchCategory.classic => Icons.watch_outlined,
        WatchCategory.pilot => Icons.flight_outlined,
        WatchCategory.smart => Icons.sensors_outlined,
      };
}

/// Visual DNA of a watch — everything the procedural renderer needs
/// to draw a unique, live-ticking timepiece.
class WatchStyle {
  final CaseShape caseShape;
  final Color caseColorLight;
  final Color caseColorDark;
  final BezelType bezelType;
  final Color bezelColor;
  final Color dialColorCenter;
  final Color dialColorEdge;
  final IndexStyle indexStyle;
  final Color indexColor;
  final HandStyle handStyle;
  final Color handColor;
  final Color accentColor; // seconds hand / bezel pip
  final StrapType strapType;
  final Color strapColor;
  final bool hasDate;
  final bool hasSubdials; // chronograph layout
  final bool guillocheDial; // engraved concentric texture

  const WatchStyle({
    this.caseShape = CaseShape.round,
    this.caseColorLight = const Color(0xFFD8DCE2),
    this.caseColorDark = const Color(0xFF6E7681),
    this.bezelType = BezelType.smooth,
    this.bezelColor = const Color(0xFFB9BEC7),
    this.dialColorCenter = const Color(0xFF1C2230),
    this.dialColorEdge = const Color(0xFF0A0D14),
    this.indexStyle = IndexStyle.baton,
    this.indexColor = const Color(0xFFE8E4D8),
    this.handStyle = HandStyle.dauphine,
    this.handColor = const Color(0xFFE8E4D8),
    this.accentColor = const Color(0xFFC9A961),
    this.strapType = StrapType.leather,
    this.strapColor = const Color(0xFF3E2C20),
    this.hasDate = true,
    this.hasSubdials = false,
    this.guillocheDial = false,
  });

  Map<String, dynamic> toMap() => {
        'caseShape': caseShape.index,
        'caseColorLight': caseColorLight.toARGB32(),
        'caseColorDark': caseColorDark.toARGB32(),
        'bezelType': bezelType.index,
        'bezelColor': bezelColor.toARGB32(),
        'dialColorCenter': dialColorCenter.toARGB32(),
        'dialColorEdge': dialColorEdge.toARGB32(),
        'indexStyle': indexStyle.index,
        'indexColor': indexColor.toARGB32(),
        'handStyle': handStyle.index,
        'handColor': handColor.toARGB32(),
        'accentColor': accentColor.toARGB32(),
        'strapType': strapType.index,
        'strapColor': strapColor.toARGB32(),
        'hasDate': hasDate,
        'hasSubdials': hasSubdials,
        'guillocheDial': guillocheDial,
      };

  factory WatchStyle.fromMap(Map<String, dynamic> m) => WatchStyle(
        caseShape: CaseShape.values[(m['caseShape'] ?? 0) as int],
        caseColorLight: Color((m['caseColorLight'] ?? 0xFFD8DCE2) as int),
        caseColorDark: Color((m['caseColorDark'] ?? 0xFF6E7681) as int),
        bezelType: BezelType.values[(m['bezelType'] ?? 0) as int],
        bezelColor: Color((m['bezelColor'] ?? 0xFFB9BEC7) as int),
        dialColorCenter: Color((m['dialColorCenter'] ?? 0xFF1C2230) as int),
        dialColorEdge: Color((m['dialColorEdge'] ?? 0xFF0A0D14) as int),
        indexStyle: IndexStyle.values[(m['indexStyle'] ?? 0) as int],
        indexColor: Color((m['indexColor'] ?? 0xFFE8E4D8) as int),
        handStyle: HandStyle.values[(m['handStyle'] ?? 0) as int],
        handColor: Color((m['handColor'] ?? 0xFFE8E4D8) as int),
        accentColor: Color((m['accentColor'] ?? 0xFFC9A961) as int),
        strapType: StrapType.values[(m['strapType'] ?? 0) as int],
        strapColor: Color((m['strapColor'] ?? 0xFF3E2C20) as int),
        hasDate: (m['hasDate'] ?? true) as bool,
        hasSubdials: (m['hasSubdials'] ?? false) as bool,
        guillocheDial: (m['guillocheDial'] ?? false) as bool,
      );

  WatchStyle copyWith({
    CaseShape? caseShape,
    Color? caseColorLight,
    Color? caseColorDark,
    BezelType? bezelType,
    Color? bezelColor,
    Color? dialColorCenter,
    Color? dialColorEdge,
    IndexStyle? indexStyle,
    Color? indexColor,
    HandStyle? handStyle,
    Color? handColor,
    Color? accentColor,
    StrapType? strapType,
    Color? strapColor,
    bool? hasDate,
    bool? hasSubdials,
    bool? guillocheDial,
  }) =>
      WatchStyle(
        caseShape: caseShape ?? this.caseShape,
        caseColorLight: caseColorLight ?? this.caseColorLight,
        caseColorDark: caseColorDark ?? this.caseColorDark,
        bezelType: bezelType ?? this.bezelType,
        bezelColor: bezelColor ?? this.bezelColor,
        dialColorCenter: dialColorCenter ?? this.dialColorCenter,
        dialColorEdge: dialColorEdge ?? this.dialColorEdge,
        indexStyle: indexStyle ?? this.indexStyle,
        indexColor: indexColor ?? this.indexColor,
        handStyle: handStyle ?? this.handStyle,
        handColor: handColor ?? this.handColor,
        accentColor: accentColor ?? this.accentColor,
        strapType: strapType ?? this.strapType,
        strapColor: strapColor ?? this.strapColor,
        hasDate: hasDate ?? this.hasDate,
        hasSubdials: hasSubdials ?? this.hasSubdials,
        guillocheDial: guillocheDial ?? this.guillocheDial,
      );
}

class Review {
  final String author;
  final double rating;
  final String text;
  final DateTime date;

  const Review({
    required this.author,
    required this.rating,
    required this.text,
    required this.date,
  });
}

class WatchProduct {
  final String id;
  final String brand;
  final String name;
  final String reference;
  final double price;
  final double? oldPrice;
  final WatchCategory category;
  final String movement;
  final String caliber;
  final double caseSizeMm;
  final String caseMaterial;
  final String crystal;
  final String waterResistance;
  final String powerReserve;
  final String strapDescription;
  final String description;
  final double rating;
  final int reviewCount;
  final int stock;
  final bool isFeatured;
  final bool isNew;
  final bool limitedEdition;
  final WatchStyle style;
  final List<Review> reviews;

  /// Null for house catalog items; set for community (seller) listings.
  final String? sellerId;
  final String? sellerName;

  const WatchProduct({
    required this.id,
    required this.brand,
    required this.name,
    required this.reference,
    required this.price,
    this.oldPrice,
    required this.category,
    required this.movement,
    required this.caliber,
    required this.caseSizeMm,
    required this.caseMaterial,
    this.crystal = 'Sapphire',
    required this.waterResistance,
    this.powerReserve = '—',
    required this.strapDescription,
    required this.description,
    this.rating = 0,
    this.reviewCount = 0,
    this.stock = 10,
    this.isFeatured = false,
    this.isNew = false,
    this.limitedEdition = false,
    this.style = const WatchStyle(),
    this.reviews = const [],
    this.sellerId,
    this.sellerName,
  });

  bool get isCommunityListing => sellerId != null;
  bool get onSale => oldPrice != null && oldPrice! > price;

  Map<String, dynamic> toMap() => {
        'id': id,
        'brand': brand,
        'name': name,
        'reference': reference,
        'price': price,
        'oldPrice': oldPrice,
        'category': category.index,
        'movement': movement,
        'caliber': caliber,
        'caseSizeMm': caseSizeMm,
        'caseMaterial': caseMaterial,
        'crystal': crystal,
        'waterResistance': waterResistance,
        'powerReserve': powerReserve,
        'strapDescription': strapDescription,
        'description': description,
        'rating': rating,
        'reviewCount': reviewCount,
        'stock': stock,
        'isFeatured': isFeatured,
        'isNew': isNew,
        'limitedEdition': limitedEdition,
        'style': style.toMap(),
        'sellerId': sellerId,
        'sellerName': sellerName,
      };

  factory WatchProduct.fromMap(Map<String, dynamic> m) => WatchProduct(
        id: m['id'] as String,
        brand: (m['brand'] ?? '') as String,
        name: (m['name'] ?? '') as String,
        reference: (m['reference'] ?? '') as String,
        price: ((m['price'] ?? 0) as num).toDouble(),
        oldPrice: (m['oldPrice'] as num?)?.toDouble(),
        category: WatchCategory.values[(m['category'] ?? 0) as int],
        movement: (m['movement'] ?? '') as String,
        caliber: (m['caliber'] ?? '') as String,
        caseSizeMm: ((m['caseSizeMm'] ?? 40) as num).toDouble(),
        caseMaterial: (m['caseMaterial'] ?? '') as String,
        crystal: (m['crystal'] ?? 'Sapphire') as String,
        waterResistance: (m['waterResistance'] ?? '') as String,
        powerReserve: (m['powerReserve'] ?? '—') as String,
        strapDescription: (m['strapDescription'] ?? '') as String,
        description: (m['description'] ?? '') as String,
        rating: ((m['rating'] ?? 0) as num).toDouble(),
        reviewCount: (m['reviewCount'] ?? 0) as int,
        stock: (m['stock'] ?? 1) as int,
        isFeatured: (m['isFeatured'] ?? false) as bool,
        isNew: (m['isNew'] ?? false) as bool,
        limitedEdition: (m['limitedEdition'] ?? false) as bool,
        style: WatchStyle.fromMap(
            Map<String, dynamic>.from(m['style'] as Map? ?? {})),
        sellerId: m['sellerId'] as String?,
        sellerName: m['sellerName'] as String?,
      );
}

class CartItem {
  final WatchProduct product;
  int quantity;
  CartItem({required this.product, this.quantity = 1});

  double get total => product.price * quantity;
}

class OrderRecord {
  final String id;
  final DateTime placedAt;
  final List<Map<String, dynamic>> items; // {product map, qty}
  final double subtotal;
  final double shipping;
  final double discount;
  final double total;
  final String address;
  final String paymentMethod;
  final String status;

  const OrderRecord({
    required this.id,
    required this.placedAt,
    required this.items,
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.total,
    required this.address,
    required this.paymentMethod,
    this.status = 'Confirmed',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'placedAt': placedAt.toIso8601String(),
        'items': items,
        'subtotal': subtotal,
        'shipping': shipping,
        'discount': discount,
        'total': total,
        'address': address,
        'paymentMethod': paymentMethod,
        'status': status,
      };

  factory OrderRecord.fromMap(Map<String, dynamic> m) => OrderRecord(
        id: m['id'] as String,
        placedAt: DateTime.tryParse((m['placedAt'] ?? '') as String) ??
            DateTime.now(),
        items: (m['items'] as List? ?? [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList(),
        subtotal: ((m['subtotal'] ?? 0) as num).toDouble(),
        shipping: ((m['shipping'] ?? 0) as num).toDouble(),
        discount: ((m['discount'] ?? 0) as num).toDouble(),
        total: ((m['total'] ?? 0) as num).toDouble(),
        address: (m['address'] ?? '') as String,
        paymentMethod: (m['paymentMethod'] ?? '') as String,
        status: (m['status'] ?? 'Confirmed') as String,
      );
}

class SellerProfile {
  final String shopName;
  final String tagline;
  final DateTime since;

  const SellerProfile({
    required this.shopName,
    required this.tagline,
    required this.since,
  });

  Map<String, dynamic> toMap() => {
        'shopName': shopName,
        'tagline': tagline,
        'since': since.toIso8601String(),
      };

  factory SellerProfile.fromMap(Map<String, dynamic> m) => SellerProfile(
        shopName: (m['shopName'] ?? '') as String,
        tagline: (m['tagline'] ?? '') as String,
        since:
            DateTime.tryParse((m['since'] ?? '') as String) ?? DateTime.now(),
      );
}
