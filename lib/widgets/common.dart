import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../screens/product_detail_screen.dart';
import '../theme.dart';
import 'watch_face.dart';

final NumberFormat money =
    NumberFormat.currency(symbol: 'Rs ', decimalDigits: 0);

class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader(this.title,
      {super.key, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 14),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: Theme.of(context).textTheme.headlineSmall),
          ),
          if (actionLabel != null)
            TextButton(onPressed: onAction, child: Text(actionLabel!)),
        ],
      ),
    );
  }
}

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  const RatingStars(this.rating, {super.key, this.size = 14});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = rating >= i + 0.75;
        final half = !filled && rating >= i + 0.25;
        return Icon(
          filled
              ? Icons.star_rounded
              : half
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          size: size,
          color: CvColors.gold,
        );
      }),
    );
  }
}

class CvBadge extends StatelessWidget {
  final String text;
  final Color color;
  const CvBadge(this.text, {super.key, this.color = CvColors.gold});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
            color: color,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1),
      ),
    );
  }
}

/// Product card used in carousels and grids.
class WatchCard extends StatelessWidget {
  final WatchProduct watch;
  final double width;
  const WatchCard({super.key, required this.watch, this.width = 185});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final wished = app.isWished(watch.id);

    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: watch.id))),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: CvColors.graphite,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: CvColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  // Watch visual
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        borderRadius:
                            BorderRadius.vertical(top: Radius.circular(20)),
                        gradient: RadialGradient(
                          radius: 0.9,
                          colors: [Color(0xFF232733), Color(0xFF14161C)],
                        ),
                      ),
                      child: Center(
                        child: Hero(
                          tag: 'watch-${watch.id}',
                          child: WatchFace(
                            style: watch.style,
                            size: width * 0.62,
                            showStrap: false,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 10,
                    left: 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (watch.onSale)
                          const CvBadge('Sale', color: CvColors.ruby)
                        else if (watch.isNew)
                          const CvBadge('New', color: CvColors.emerald)
                        else if (watch.limitedEdition)
                          const CvBadge('Limited'),
                        if (watch.isCommunityListing)
                          const Padding(
                            padding: EdgeInsets.only(top: 4),
                            child: CvBadge('Community', color: CvColors.azure),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => app.toggleWishlist(watch.id),
                      icon: Icon(
                        wished
                            ? Icons.favorite_rounded
                            : Icons.favorite_outline_rounded,
                        color: wished ? CvColors.ruby : CvColors.fog,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    watch.brand.toUpperCase(),
                    style: const TextStyle(
                        color: CvColors.gold,
                        fontSize: 10,
                        letterSpacing: 1.4,
                        fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    watch.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: CvColors.ivory,
                        fontWeight: FontWeight.w600,
                        fontSize: 14),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        money.format(watch.price),
                        style: const TextStyle(
                            color: CvColors.ivory,
                            fontWeight: FontWeight.w700,
                            fontSize: 14),
                      ),
                      if (watch.onSale) ...[
                        const SizedBox(width: 6),
                        Text(
                          money.format(watch.oldPrice),
                          style: const TextStyle(
                            color: CvColors.fog,
                            fontSize: 11,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: CvColors.fog,
                          ),
                        ),
                      ],
                      const Spacer(),
                      RatingStars(watch.rating, size: 11),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showCvSnack(BuildContext context, String message, {IconData? icon}) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Row(
      children: [
        Icon(icon ?? Icons.check_circle_outline_rounded,
            color: CvColors.gold, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(message)),
      ],
    ),
    duration: const Duration(seconds: 2),
  ));
}

