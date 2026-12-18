import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_face.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<AppState>().orders;

    return Scaffold(
      appBar: AppBar(title: const Text('My Orders')),
      body: orders.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.receipt_long_outlined,
                      size: 64, color: CvColors.fog.withValues(alpha: 0.5)),
                  const SizedBox(height: 16),
                  Text('No orders yet',
                      style: Theme.of(context).textTheme.headlineSmall),
                ],
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, i) => _orderCard(context, orders[i]),
            ),
    );
  }

  Widget _orderCard(BuildContext context, OrderRecord o) {
    final watches = o.items
        .map((m) => WatchProduct.fromMap(
            Map<String, dynamic>.from(m['product'] as Map)))
        .toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CvColors.graphite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CvColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(o.id,
                    style: const TextStyle(
                        color: CvColors.gold,
                        fontWeight: FontWeight.w700,
                        fontSize: 13)),
              ),
              CvBadge(o.status, color: CvColors.emerald),
            ],
          ),
          const SizedBox(height: 4),
          Text(DateFormat('d MMM y · HH:mm').format(o.placedAt),
              style: const TextStyle(color: CvColors.fog, fontSize: 12)),
          const SizedBox(height: 12),
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: watches.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) => Container(
                width: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const RadialGradient(
                      colors: [Color(0xFF232733), Color(0xFF14161C)]),
                  border: Border.all(color: CvColors.line),
                ),
                child: Center(
                  child: WatchFace(
                      style: watches[i].style,
                      size: 40,
                      showStrap: false,
                      ticking: false),
                ),
              ),
            ),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Text(
                  '${o.items.fold<int>(0, (a, m) => a + (m['qty'] as int))} item(s)',
                  style: const TextStyle(color: CvColors.fog, fontSize: 13)),
              const Spacer(),
              Text(money.format(o.total),
                  style: const TextStyle(
                      color: CvColors.ivory,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
            ],
          ),
        ],
      ),
    );
  }
}
