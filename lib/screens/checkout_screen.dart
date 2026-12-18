import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'order_success_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _street = TextEditingController();
  final _city = TextEditingController();
  final _zip = TextEditingController();
  String _payment = 'Card';
  bool _busy = false;

  static const _payments = [
    ('Card', Icons.credit_card_rounded, 'Credit / debit card'),
    ('Wallet', Icons.account_balance_wallet_rounded, 'Digital wallet'),
    ('COD', Icons.local_shipping_outlined, 'Cash on delivery'),
  ];

  @override
  void dispose() {
    _name.dispose();
    _street.dispose();
    _city.dispose();
    _zip.dispose();
    super.dispose();
  }

  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    final app = context.read<AppState>();
    // Simulated payment processing.
    await Future.delayed(const Duration(milliseconds: 1400));
    final order = await app.placeOrder(
      address:
          '${_name.text.trim()}, ${_street.text.trim()}, ${_city.text.trim()} ${_zip.text.trim()}',
      paymentMethod: _payment,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => OrderSuccessScreen(order: order)));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Shipping address',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _name,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full name'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _street,
                  decoration:
                      const InputDecoration(labelText: 'Street address'),
                  validator: _required,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        controller: _city,
                        decoration: const InputDecoration(labelText: 'City'),
                        validator: _required,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _zip,
                        decoration:
                            const InputDecoration(labelText: 'ZIP code'),
                        validator: _required,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                Text('Payment',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 14),
                for (final (key, icon, label) in _payments)
                  GestureDetector(
                    onTap: () => setState(() => _payment = key),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: CvColors.graphite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              _payment == key ? CvColors.gold : CvColors.line,
                          width: _payment == key ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(icon,
                              color: _payment == key
                                  ? CvColors.gold
                                  : CvColors.fog),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(label,
                                style: const TextStyle(
                                    color: CvColors.ivory,
                                    fontWeight: FontWeight.w500)),
                          ),
                          Icon(
                            _payment == key
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: _payment == key
                                ? CvColors.gold
                                : CvColors.fog,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: CvColors.graphite,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: CvColors.line),
                  ),
                  child: Column(
                    children: [
                      _row('Items (${app.cartCount})',
                          money.format(app.cartSubtotal)),
                      _row(
                          'Shipping',
                          app.shippingFee == 0
                              ? 'Free'
                              : money.format(app.shippingFee)),
                      if (app.promoDiscount > 0)
                        _row('Discount', '-${money.format(app.promoDiscount)}'),
                      const Divider(height: 20),
                      _row('Total', money.format(app.cartTotal), bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton.icon(
                  onPressed: _busy ? null : _placeOrder,
                  icon: _busy
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Icon(Icons.lock_rounded, size: 18),
                  label: Text(_busy
                      ? 'PROCESSING…'
                      : 'PAY ${money.format(app.cartTotal)}'),
                ),
                const SizedBox(height: 10),
                const Center(
                  child: Text(
                    'Demo checkout — no real payment is processed.',
                    style: TextStyle(color: CvColors.fog, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: TextStyle(
                  color: bold ? CvColors.ivory : CvColors.fog,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: CvColors.ivory,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
                  fontSize: bold ? 17 : 14)),
        ],
      ),
    );
  }
}
