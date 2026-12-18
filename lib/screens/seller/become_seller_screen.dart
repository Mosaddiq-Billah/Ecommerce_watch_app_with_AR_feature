import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import 'add_listing_screen.dart';

class BecomeSellerScreen extends StatefulWidget {
  const BecomeSellerScreen({super.key});

  @override
  State<BecomeSellerScreen> createState() => _BecomeSellerScreenState();
}

class _BecomeSellerScreenState extends State<BecomeSellerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _shop = TextEditingController();
  final _tagline = TextEditingController();
  bool _agreed = false;
  bool _busy = false;

  @override
  void dispose() {
    _shop.dispose();
    _tagline.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      showCvSnack(context, 'Please accept the seller agreement',
          icon: Icons.error_outline_rounded);
      return;
    }
    setState(() => _busy = true);
    await context
        .read<AppState>()
        .becomeSeller(_shop.text.trim(), _tagline.text.trim());
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AddListingScreen()));
  }

  @override
  Widget build(BuildContext context) {
    const perks = [
      (Icons.public_rounded, 'Reach collectors',
          'Your listings appear in Home and Explore for every member.'),
      (Icons.design_services_rounded, 'Studio-grade listings',
          'Design a live product render — no photography needed.'),
      (Icons.verified_user_outlined, 'Trust built in',
          'ChronoVault inspects and escrows every community sale.'),
      (Icons.payments_outlined, 'Fair fees',
          'A flat 5% on completed sales. No listing fees, ever.'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Become a Seller')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GoldText('Open your boutique',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 10),
                const Text(
                  'Turn your collection into a storefront and sell to '
                  'thousands of fellow collectors.',
                  style: TextStyle(color: CvColors.fog, height: 1.5),
                ),
                const SizedBox(height: 26),
                for (final (icon, title, body) in perks)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: CvColors.graphite,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: CvColors.line),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: CvColors.gold, size: 24),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title,
                                  style: const TextStyle(
                                      color: CvColors.ivory,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 4),
                              Text(body,
                                  style: const TextStyle(
                                      color: CvColors.fog,
                                      fontSize: 13,
                                      height: 1.4)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _shop,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Boutique name',
                    prefixIcon: Icon(Icons.storefront_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'At least 3 characters'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _tagline,
                  decoration: const InputDecoration(
                    labelText: 'Tagline (e.g. "Vintage divers, lovingly kept")',
                    prefixIcon: Icon(Icons.format_quote_rounded),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Give your boutique a tagline'
                      : null,
                ),
                const SizedBox(height: 10),
                CheckboxListTile(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  activeColor: CvColors.gold,
                  checkColor: const Color(0xFF14110A),
                  title: const Text(
                    'I agree to the seller terms: authentic items only, '
                    'accurate descriptions, 5% commission on sales.',
                    style: TextStyle(color: CvColors.fog, fontSize: 12.5),
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _busy ? null : _submit,
                  child: _busy
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5))
                      : const Text('OPEN MY BOUTIQUE'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
