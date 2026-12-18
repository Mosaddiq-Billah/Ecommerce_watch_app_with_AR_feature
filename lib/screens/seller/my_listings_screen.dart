import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/watch_face.dart';
import '../product_detail_screen.dart';
import 'add_listing_screen.dart';

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final auth = context.watch<AuthService>();
    final listings = app.myListings(auth.user?.uid ?? '');
    final shop = app.sellerProfile;

    return Scaffold(
      appBar: AppBar(title: const Text('My Boutique')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: CvColors.gold,
        foregroundColor: const Color(0xFF14110A),
        onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddListingScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('NEW LISTING',
            style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1)),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (shop != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF2A2416), Color(0xFF14161C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    border: Border.all(
                        color: CvColors.gold.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GoldText(shop.shopName,
                          style:
                              Theme.of(context).textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text('“${shop.tagline}”',
                          style: const TextStyle(
                              color: CvColors.fog,
                              fontStyle: FontStyle.italic,
                              fontSize: 13)),
                      const SizedBox(height: 10),
                      Text(
                        '${listings.length} active listing(s)',
                        style: const TextStyle(
                            color: CvColors.gold, fontSize: 12.5),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(
              child: listings.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.storefront_outlined,
                              size: 64,
                              color: CvColors.fog.withValues(alpha: 0.5)),
                          const SizedBox(height: 16),
                          Text('Your shelf is empty',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall),
                          const SizedBox(height: 8),
                          const Text('Publish your first watch to get going.',
                              style: TextStyle(color: CvColors.fog)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
                      itemCount: listings.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final w = listings[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: CvColors.graphite,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: CvColors.line),
                          ),
                          child: Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            ProductDetailScreen(
                                                productId: w.id))),
                                child: Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(12),
                                    gradient: const RadialGradient(colors: [
                                      Color(0xFF232733),
                                      Color(0xFF14161C)
                                    ]),
                                  ),
                                  child: Center(
                                    child: WatchFace(
                                        style: w.style,
                                        size: 46,
                                        showStrap: false),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(w.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: CvColors.ivory,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 3),
                                    Text(
                                        '${money.format(w.price)} · ${w.stock} in stock',
                                        style: const TextStyle(
                                            color: CvColors.fog,
                                            fontSize: 12.5)),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    color: CvColors.ruby,
                                    size: 22),
                                onPressed: () => _confirmDelete(context, w.id,
                                    w.name, context.read<AppState>()),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
      BuildContext context, String id, String name, AppState app) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CvColors.graphite,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Remove listing?',
            style: TextStyle(color: CvColors.ivory)),
        content: Text('“$name” will be removed from the community market.',
            style: const TextStyle(color: CvColors.fog)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('KEEP')),
          TextButton(
            onPressed: () {
              app.removeListing(id);
              Navigator.pop(ctx);
            },
            child:
                const Text('REMOVE', style: TextStyle(color: CvColors.ruby)),
          ),
        ],
      ),
    );
  }
}
