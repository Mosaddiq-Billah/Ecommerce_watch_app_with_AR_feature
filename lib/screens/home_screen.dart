import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/watch_face.dart';
import 'explore_screen.dart';
import 'product_detail_screen.dart';
import 'wishlist_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final auth = context.watch<AuthService>();
    final hero = app.featured.isNotEmpty ? app.featured.first : app.catalog.first;

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // ---------- header ----------
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _greeting(),
                            style: const TextStyle(
                                color: CvColors.fog, fontSize: 13),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            auth.user?.displayName ?? 'Collector',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const WishlistScreen())),
                      icon: Badge(
                        isLabelVisible: app.wishlist.isNotEmpty,
                        label: Text('${app.wishlist.length}'),
                        backgroundColor: CvColors.ruby,
                        child: const Icon(Icons.favorite_outline_rounded,
                            color: CvColors.ivory),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ---------- hero banner ----------
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                child: GestureDetector(
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) =>
                          ProductDetailScreen(productId: hero.id))),
                  child: Container(
                    height: 190,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2A2416), Color(0xFF14161C)],
                      ),
                      border: Border.all(
                          color: CvColors.gold.withValues(alpha: 0.35)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const CvBadge('Watch of the week'),
                                const SizedBox(height: 10),
                                Text(
                                  '${hero.brand}\n${hero.name}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineSmall
                                      ?.copyWith(height: 1.15),
                                ),
                                const SizedBox(height: 8),
                                Text(money.format(hero.price),
                                    style: const TextStyle(
                                        color: CvColors.goldBright,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16)),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 18),
                          child: WatchFace(
                              style: hero.style, size: 130, showStrap: false),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // ---------- categories ----------
            const SliverToBoxAdapter(
              child: SectionHeader('Browse by style')),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 92,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: WatchCategory.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final cat = WatchCategory.values[i];
                    return GestureDetector(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                            builder: (_) =>
                                ExploreScreen(initialCategory: cat)),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: CvColors.slate,
                              shape: BoxShape.circle,
                              border: Border.all(color: CvColors.line),
                            ),
                            child:
                                Icon(cat.icon, color: CvColors.gold, size: 26),
                          ),
                          const SizedBox(height: 8),
                          Text(cat.label,
                              style: const TextStyle(
                                  color: CvColors.fog, fontSize: 12)),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            // ---------- featured carousel ----------
            SliverToBoxAdapter(
              child: SectionHeader(
                'Featured collection',
                actionLabel: 'See all',
                onAction: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const ExploreScreen())),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 262,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: app.featured.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => WatchCard(watch: app.featured[i]),
                ),
              ),
            ),

            // ---------- community market ----------
            if (app.communityListings.isNotEmpty) ...[
              const SliverToBoxAdapter(
                  child: SectionHeader('Community market')),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 262,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: app.communityListings.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) =>
                        WatchCard(watch: app.communityListings[i]),
                  ),
                ),
              ),
            ],

            // ---------- new arrivals grid ----------
            const SliverToBoxAdapter(child: SectionHeader('New arrivals')),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 30),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 230,
                  mainAxisSpacing: 14,
                  crossAxisSpacing: 14,
                  childAspectRatio: 0.72,
                ),
                delegate: SliverChildBuilderDelegate(
                  (_, i) => WatchCard(
                      watch: app.newArrivals[i], width: double.infinity),
                  childCount: app.newArrivals.length,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }
}
