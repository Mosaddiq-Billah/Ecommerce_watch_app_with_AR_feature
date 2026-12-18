import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_face.dart';
import 'cart_screen.dart';
import 'try_on_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  const ProductDetailScreen({super.key, required this.productId});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final watch = app.byId(widget.productId);
    if (watch == null) {
      return const Scaffold(
          body: Center(
              child: Text('This listing is no longer available',
                  style: TextStyle(color: CvColors.fog))));
    }
    final wished = app.isWished(watch.id);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 360,
            leading: _circleButton(
              icon: Icons.arrow_back_rounded,
              onTap: () => Navigator.pop(context),
            ),
            actions: [
              _circleButton(
                icon: wished
                    ? Icons.favorite_rounded
                    : Icons.favorite_outline_rounded,
                color: wished ? CvColors.ruby : CvColors.ivory,
                onTap: () => app.toggleWishlist(watch.id),
              ),
              const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: RadialGradient(
                    radius: 1.0,
                    center: Alignment(0, -0.2),
                    colors: [Color(0xFF2B3040), Color(0xFF0B0C10)],
                  ),
                ),
                child: SafeArea(
                  child: Center(
                    child: Hero(
                      tag: 'watch-${watch.id}',
                      child: WatchFace(
                          style: watch.style, size: 210, showStrap: true),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 120),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // badges + brand + name
                  Row(
                    children: [
                      if (watch.limitedEdition) ...[
                        const CvBadge('Limited edition'),
                        const SizedBox(width: 8),
                      ],
                      if (watch.isNew) ...[
                        const CvBadge('New', color: CvColors.emerald),
                        const SizedBox(width: 8),
                      ],
                      if (watch.onSale)
                        const CvBadge('Sale', color: CvColors.ruby),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(watch.brand.toUpperCase(),
                      style: const TextStyle(
                          color: CvColors.gold,
                          letterSpacing: 2,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(watch.name,
                      style: Theme.of(context).textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text('Ref. ${watch.reference}',
                      style:
                          const TextStyle(color: CvColors.fog, fontSize: 13)),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      RatingStars(watch.rating, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        '${watch.rating}  ·  ${watch.reviewCount} reviews',
                        style: const TextStyle(
                            color: CvColors.fog, fontSize: 13),
                      ),
                      const Spacer(),
                      Text(
                        watch.stock <= 5
                            ? 'Only ${watch.stock} left'
                            : 'In stock',
                        style: TextStyle(
                          color: watch.stock <= 5
                              ? CvColors.ruby
                              : CvColors.emerald,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (watch.isCommunityListing) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CvColors.azure.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: CvColors.azure.withValues(alpha: 0.35)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 18,
                            backgroundColor: CvColors.slate,
                            child: Icon(Icons.storefront_rounded,
                                color: CvColors.azure, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(watch.sellerName ?? 'Community seller',
                                    style: const TextStyle(
                                        color: CvColors.ivory,
                                        fontWeight: FontWeight.w600)),
                                const Text('Community marketplace listing',
                                    style: TextStyle(
                                        color: CvColors.fog, fontSize: 12)),
                              ],
                            ),
                          ),
                          const Icon(Icons.verified_outlined,
                              color: CvColors.azure, size: 20),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
                  Text(watch.description,
                      style: const TextStyle(
                          color: CvColors.fog, height: 1.6, fontSize: 14.5)),

                  const SizedBox(height: 26),
                  Text('Specifications',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 14),
                  _specGrid(watch),

                  const SizedBox(height: 26),
                  // Try on button
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) =>
                              TryOnScreen(initialWatchId: watch.id)),
                    ),
                    icon: const Icon(Icons.view_in_ar_rounded),
                    label: const Text('TRY IT ON YOUR WRIST'),
                  ),

                  if (watch.reviews.isNotEmpty) ...[
                    const SizedBox(height: 30),
                    Text('Reviews',
                        style: Theme.of(context).textTheme.headlineSmall),
                    const SizedBox(height: 12),
                    for (final r in watch.reviews) _reviewTile(r),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),

      // ---------- buy bar ----------
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: const BoxDecoration(
          color: CvColors.graphite,
          border: Border(top: BorderSide(color: CvColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (watch.onSale)
                    Text(money.format(watch.oldPrice),
                        style: const TextStyle(
                            color: CvColors.fog,
                            fontSize: 12,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: CvColors.fog)),
                  Text(money.format(watch.price * _qty),
                      style: const TextStyle(
                          color: CvColors.ivory,
                          fontSize: 20,
                          fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(width: 16),
              // qty stepper
              Container(
                decoration: BoxDecoration(
                  color: CvColors.slate,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: CvColors.line),
                ),
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.remove_rounded,
                          color: CvColors.ivory, size: 18),
                      onPressed: _qty > 1
                          ? () => setState(() => _qty--)
                          : null,
                    ),
                    Text('$_qty',
                        style: const TextStyle(
                            color: CvColors.ivory,
                            fontWeight: FontWeight.w700)),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add_rounded,
                          color: CvColors.ivory, size: 18),
                      onPressed: _qty < watch.stock
                          ? () => setState(() => _qty++)
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    app.addToCart(watch.id, qty: _qty);
                    showCvSnack(context, 'Added to your vault bag',
                        icon: Icons.shopping_bag_rounded);
                  },
                  onLongPress: () {
                    app.addToCart(watch.id, qty: _qty);
                    Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => const CartScreen(standalone: true)));
                  },
                  child: const Text('ADD TO BAG'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circleButton(
      {required IconData icon,
      required VoidCallback onTap,
      Color color = CvColors.ivory}) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: Material(
        color: Colors.black.withValues(alpha: 0.35),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }

  Widget _specGrid(WatchProduct w) {
    final specs = <(IconData, String, String)>[
      (Icons.settings_rounded, 'Movement', w.movement),
      (Icons.precision_manufacturing_outlined, 'Caliber', w.caliber),
      (Icons.straighten_rounded, 'Case size', '${w.caseSizeMm} mm'),
      (Icons.shield_outlined, 'Material', w.caseMaterial),
      (Icons.lens_outlined, 'Crystal', w.crystal),
      (Icons.water_drop_outlined, 'Water resist', w.waterResistance),
      (Icons.battery_charging_full_rounded, 'Power reserve', w.powerReserve),
      (Icons.link_rounded, 'Strap', w.strapDescription),
    ];
    return Column(
      children: [
        for (final (icon, label, value) in specs)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: CvColors.graphite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CvColors.line),
            ),
            child: Row(
              children: [
                Icon(icon, color: CvColors.gold, size: 20),
                const SizedBox(width: 14),
                SizedBox(
                  width: 105,
                  child: Text(label,
                      style: const TextStyle(
                          color: CvColors.fog, fontSize: 13)),
                ),
                Expanded(
                  child: Text(value,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                          color: CvColors.ivory,
                          fontSize: 13,
                          fontWeight: FontWeight.w500)),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _reviewTile(Review r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CvColors.graphite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CvColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: CvColors.slate,
                child: Text(r.author[0],
                    style: const TextStyle(
                        color: CvColors.gold, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.author,
                        style: const TextStyle(
                            color: CvColors.ivory,
                            fontWeight: FontWeight.w600,
                            fontSize: 14)),
                    Text(DateFormat.yMMMd().format(r.date),
                        style: const TextStyle(
                            color: CvColors.fog, fontSize: 11)),
                  ],
                ),
              ),
              RatingStars(r.rating),
            ],
          ),
          const SizedBox(height: 10),
          Text(r.text,
              style: const TextStyle(
                  color: CvColors.fog, height: 1.5, fontSize: 13.5)),
        ],
      ),
    );
  }
}
