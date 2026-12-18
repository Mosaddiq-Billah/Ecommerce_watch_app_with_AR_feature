import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_face.dart';
import 'checkout_screen.dart';

class CartScreen extends StatefulWidget {
  final bool standalone;
  const CartScreen({super.key, this.standalone = false});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _promo = TextEditingController();

  @override
  void dispose() {
    _promo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final items = app.cartItems;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Bag'),
        automaticallyImplyLeading: widget.standalone,
      ),
      body: items.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.shopping_bag_outlined,
                      size: 64, color: CvColors.fog.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  Text('Your bag is empty',
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  const Text('Time waits for no one — start browsing.',
                      style: TextStyle(color: CvColors.fog)),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _cartTile(app, items[i]),
                  ),
                ),
                _summary(app),
              ],
            ),
    );
  }

  Widget _cartTile(AppState app, CartItem item) {
    final w = item.product;
    return Dismissible(
      key: ValueKey(w.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        app.removeFromCart(w.id);
        showCvSnack(context, '${w.name} removed',
            icon: Icons.delete_outline_rounded);
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: CvColors.ruby.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: CvColors.ruby),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CvColors.graphite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: CvColors.line),
        ),
        child: Row(
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const RadialGradient(
                    colors: [Color(0xFF232733), Color(0xFF14161C)]),
              ),
              child: Center(
                  child:
                      WatchFace(style: w.style, size: 54, showStrap: false)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(w.brand.toUpperCase(),
                      style: const TextStyle(
                          color: CvColors.gold,
                          fontSize: 10,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(w.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: CvColors.ivory,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text(money.format(w.price),
                      style: const TextStyle(
                          color: CvColors.ivory,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                ],
              ),
            ),
            Column(
              children: [
                _stepBtn(Icons.add_rounded,
                    () => app.setCartQty(w.id, item.quantity + 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text('${item.quantity}',
                      style: const TextStyle(
                          color: CvColors.ivory,
                          fontWeight: FontWeight.w700)),
                ),
                _stepBtn(Icons.remove_rounded,
                    () => app.setCartQty(w.id, item.quantity - 1)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: CvColors.slate,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: CvColors.line),
        ),
        child: Icon(icon, size: 16, color: CvColors.ivory),
      ),
    );
  }

  Widget _summary(AppState app) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      decoration: const BoxDecoration(
        color: CvColors.graphite,
        border: Border(top: BorderSide(color: CvColors.line)),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // promo
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _promo,
                    decoration: const InputDecoration(
                      hintText: 'Promo code (try CHRONO10)',
                      prefixIcon: Icon(Icons.local_offer_outlined),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () {
                    final ok = app.applyPromo(_promo.text.trim());
                    showCvSnack(
                        context,
                        ok
                            ? '10% off applied'
                            : 'That code isn\'t valid',
                        icon: ok
                            ? Icons.local_offer_rounded
                            : Icons.error_outline_rounded);
                  },
                  child: const Text('APPLY'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _row('Subtotal', money.format(app.cartSubtotal)),
            _row('Shipping',
                app.shippingFee == 0 ? 'Free' : money.format(app.shippingFee)),
            if (app.promoDiscount > 0)
              _row('Promo (CHRONO10)', '-${money.format(app.promoDiscount)}',
                  color: CvColors.emerald),
            const Divider(height: 22),
            _row('Total', money.format(app.cartTotal), bold: true),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => const CheckoutScreen())),
              child: const Text('PROCEED TO CHECKOUT'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value,
      {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  color: bold ? CvColors.ivory : CvColors.fog,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
                  fontSize: bold ? 16 : 14)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: color ?? CvColors.ivory,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  fontSize: bold ? 18 : 14)),
        ],
      ),
    );
  }
}
