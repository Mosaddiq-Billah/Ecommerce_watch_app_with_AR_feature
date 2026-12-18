import 'package:material_ui/material_ui.dart';

import '../models/watch.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'shell.dart';

class OrderSuccessScreen extends StatefulWidget {
  final OrderRecord order;
  const OrderSuccessScreen({super.key, required this.order});

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const Spacer(),
              ScaleTransition(
                scale: CurvedAnimation(parent: _c, curve: Curves.elasticOut),
                child: Container(
                  width: 110,
                  height: 110,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: CvColors.emerald.withValues(alpha: 0.12),
                    border: Border.all(color: CvColors.emerald, width: 2),
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: CvColors.emerald, size: 56),
                ),
              ),
              const SizedBox(height: 28),
              Text('Order confirmed',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 10),
              Text('Order ${o.id}',
                  style:
                      const TextStyle(color: CvColors.gold, fontSize: 14)),
              const SizedBox(height: 10),
              const Text(
                'Your timepiece is being prepared with care. '
                'A watchmaker will inspect it before dispatch.',
                textAlign: TextAlign.center,
                style: TextStyle(color: CvColors.fog, height: 1.5),
              ),
              const SizedBox(height: 28),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: CvColors.graphite,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CvColors.line),
                ),
                child: Column(
                  children: [
                    _row('Items',
                        '${o.items.fold<int>(0, (a, m) => a + (m['qty'] as int))}'),
                    _row('Payment', o.paymentMethod),
                    _row('Deliver to', o.address, small: true),
                    const Divider(height: 20),
                    _row('Total paid', money.format(o.total), bold: true),
                  ],
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const ShellScreen()),
                    (_) => false),
                child: const Text('CONTINUE SHOPPING'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _row(String label, String value,
      {bool bold = false, bool small = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: CvColors.fog)),
          const SizedBox(width: 20),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                color: CvColors.ivory,
                fontSize: small ? 12.5 : (bold ? 17 : 14),
                fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
