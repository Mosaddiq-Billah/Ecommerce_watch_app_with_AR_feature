import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../services/auth_service.dart';
import '../theme.dart';
import 'auth/welcome_screen.dart';
import 'orders_screen.dart';
import 'seller/become_seller_screen.dart';
import 'seller/my_listings_screen.dart';
import 'wishlist_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final app = context.watch<AppState>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // ---------- header card ----------
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: const LinearGradient(
                  colors: [Color(0xFF2A2416), Color(0xFF14161C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border:
                    Border.all(color: CvColors.gold.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: CvColors.gold.withValues(alpha: 0.18),
                    child: Text(
                      (user?.displayName.isNotEmpty ?? false)
                          ? user!.displayName[0].toUpperCase()
                          : 'C',
                      style: const TextStyle(
                          color: CvColors.goldBright,
                          fontSize: 26,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.displayName ?? 'Guest',
                            style:
                                Theme.of(context).textTheme.headlineSmall),
                        const SizedBox(height: 2),
                        Text(user?.email ?? '',
                            style: const TextStyle(
                                color: CvColors.fog, fontSize: 13)),
                        if (app.isSeller) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.storefront_rounded,
                                  color: CvColors.gold, size: 14),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  app.sellerProfile!.shopName,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: CvColors.gold,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (!auth.firebaseReady)
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: CvColors.azure.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: CvColors.azure.withValues(alpha: 0.35)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cloud_off_rounded,
                        color: CvColors.azure, size: 20),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Demo mode — connect Firebase (see README) to sync '
                        'your account, orders and listings to the cloud.',
                        style: TextStyle(color: CvColors.fog, fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),

            // ---------- seller section ----------
            if (app.isSeller) ...[
              _tile(
                context,
                icon: Icons.storefront_rounded,
                title: 'My boutique',
                subtitle:
                    '${app.myListings(user?.uid ?? '').length} active listing(s)',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const MyListingsScreen())),
              ),
            ] else
              _tile(
                context,
                icon: Icons.sell_outlined,
                title: 'Become a seller',
                subtitle: 'Open your boutique and sell to collectors',
                highlight: true,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const BecomeSellerScreen())),
              ),

            _tile(
              context,
              icon: Icons.receipt_long_outlined,
              title: 'My orders',
              subtitle: '${app.orders.length} order(s)',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OrdersScreen())),
            ),
            _tile(
              context,
              icon: Icons.favorite_outline_rounded,
              title: 'Wishlist',
              subtitle: '${app.wishlist.length} saved',
              onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const WishlistScreen())),
            ),
            _tile(
              context,
              icon: Icons.verified_user_outlined,
              title: 'Asli Passport',
              subtitle: 'NFC chip + engraved serial on every watch',
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'LAMHA',
                applicationVersion: '1.0.0',
                children: const [
                  Text(
                    'Ghari nahi, woh lamha dein — don\'t give a watch, give '
                    'the moment. Every LAMHA carries an Asli Passport: an '
                    'NFC chip and engraved serial. Tap a phone to see it is '
                    'real. Free engraving, a hand-stitched Sialkot strap '
                    'and an indigo keepsake box with every order.',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: CvColors.ruby,
                side: const BorderSide(color: CvColors.ruby),
              ),
              onPressed: () async {
                await context.read<AuthService>().signOut();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                          builder: (_) => const WelcomeScreen()),
                      (_) => false);
                }
              },
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('SIGN OUT'),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    bool highlight = false,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: CvColors.graphite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: highlight ? CvColors.gold : CvColors.line,
            width: highlight ? 1.3 : 1),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        leading: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: (highlight ? CvColors.gold : CvColors.slate)
                .withValues(alpha: highlight ? 0.15 : 1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon,
              color: highlight ? CvColors.gold : CvColors.ivory, size: 22),
        ),
        title: Text(title,
            style: const TextStyle(
                color: CvColors.ivory, fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle,
            style: const TextStyle(color: CvColors.fog, fontSize: 12.5)),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: CvColors.fog, size: 22),
      ),
    );
  }
}
