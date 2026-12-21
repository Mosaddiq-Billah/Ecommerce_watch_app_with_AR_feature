import 'package:material_ui/material_ui.dart';
import '../models/watch.dart';

/// LAMHA — Timeless Moments. The six collections from Catalogue Vol. I:
/// none above Rs 7,000. Every watch carries a full visual DNA so the
/// renderer can draw it live. All include a Sialkot leather strap, the
/// Asli Passport (NFC), free engraving and a free strap swap.
final List<WatchProduct> houseCatalog = [
  WatchProduct(
    id: 'lm-001',
    brand: 'LAMHA',
    name: 'Pal Essential پل',
    reference: 'LM-PAL-40',
    price: 3500,
    category: WatchCategory.classic,
    movement: 'Japanese Quartz',
    caliber: 'Miyota-class Japanese quartz, gold-plated coil',
    caseSizeMm: 40,
    caseMaterial: '316L Stainless Steel',
    waterResistance: '50 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Steel jubilee bracelet + free Sialkot leather swap',
    description:
        'Inspired by "Pal": a moment. Your first real watch. For good. '
        'A deep charcoal sunburst dial in 36 or 40 mm polished steel, '
        'hardened mineral crystal and 50 m water resistance — built for a '
        'first salary and tired of fakes. Ships with the Asli Passport '
        '(NFC chip and engraved serial: tap a phone to see it is real), '
        'free engraving of a date, a time or a place, and the indigo '
        'LAMHA box with its red Nuqta seal.',
    rating: 4.8,
    reviewCount: 612,
    stock: 25,
    isFeatured: true,
    style: const WatchStyle(
      caseShape: CaseShape.round,
      caseColorLight: Color(0xFFDDE1E7),
      caseColorDark: Color(0xFF707682),
      bezelType: BezelType.smooth,
      bezelColor: Color(0xFFCBD0D8),
      dialColorCenter: Color(0xFF3A3F46),
      dialColorEdge: Color(0xFF121418),
      indexStyle: IndexStyle.baton,
      indexColor: Color(0xFFE8ECF2),
      handStyle: HandStyle.sword,
      handColor: Color(0xFFE8ECF2),
      accentColor: Color(0xFFC7A25B),
      strapType: StrapType.metal,
      strapColor: Color(0xFF8B929D),
      hasDate: true,
    ),
    reviews: [
      Review(
        author: 'Bilal K.',
        rating: 5,
        text:
            'Pehli tankhwah, pehli LAMHA. Tapped the Asli Passport in front '
            'of my friends — asli, proven.',
        date: DateTime(2026, 10, 14),
      ),
      Review(
        author: 'Ayesha M.',
        rating: 4.5,
        text: 'Got my father\'s name engraved. The box alone is a gift.',
        date: DateTime(2026, 9, 2),
      ),
    ],
  ),
  WatchProduct(
    id: 'lm-002',
    brand: 'LAMHA',
    name: 'Harf حرف',
    reference: 'LM-HRF-39',
    price: 4500,
    category: WatchCategory.classic,
    movement: 'Japanese Quartz',
    caliber: 'Japanese quartz, hardened mineral crystal',
    caseSizeMm: 39,
    caseMaterial: 'Gold-tone Stainless Steel',
    waterResistance: '30 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Gold-tone beads-of-rice bracelet, free strap swap',
    description:
        'Inspired by Urdu numerals 1–12. An ivory dial carrying hand-drawn '
        'Nastaliq numerals — the first watch to tell time in the script we '
        'think in. 39 mm, Japanese quartz, hardened mineral crystal. '
        '"Ghar waqt bhejiye. Send time home." Order from London, Dubai or '
        'Houston; delivered in Pakistan with a handwritten note.',
    rating: 4.7,
    reviewCount: 438,
    stock: 18,
    isNew: true,
    style: const WatchStyle(
      caseShape: CaseShape.round,
      caseColorLight: Color(0xFFF2D98A),
      caseColorDark: Color(0xFFA67C27),
      bezelType: BezelType.smooth,
      bezelColor: Color(0xFFE3BC5E),
      dialColorCenter: Color(0xFFF4EFE2),
      dialColorEdge: Color(0xFFE4DAC2),
      indexStyle: IndexStyle.arabic,
      indexColor: Color(0xFF6B5518),
      handStyle: HandStyle.dauphine,
      handColor: Color(0xFF6B5518),
      accentColor: Color(0xFFC7A25B),
      strapType: StrapType.metal,
      strapColor: Color(0xFFD3AF5E),
      hasDate: false,
    ),
    reviews: [
      Review(
        author: 'Usman T.',
        rating: 5,
        text:
            'Sent one home for Eid from Manchester. Abbu wears it to every '
            'namaz now.',
        date: DateTime(2026, 11, 8),
      ),
    ],
  ),
  WatchProduct(
    id: 'lm-003',
    brand: 'LAMHA',
    name: 'Kashi کاشی',
    reference: 'LM-KSH-36',
    price: 4900,
    category: WatchCategory.sport,
    movement: 'Japanese Quartz',
    caliber: 'Japanese quartz, glazed-look lacquer dial',
    caseSizeMm: 36,
    caseMaterial: 'Brushed Stainless Steel',
    waterResistance: '50 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Integrated steel bracelet, free Sialkot strap swap',
    description:
        'Inspired by Multani blue tile glaze. Cobalt and turquoise pooled '
        'into a glazed-look dial, set in a 36 mm integrated-bracelet case. '
        'Unisex, Japanese quartz, and the glaze of Multan on your wrist. '
        'Includes the Asli Passport, free engraving and a free strap swap.',
    rating: 4.8,
    reviewCount: 356,
    stock: 15,
    isFeatured: true,
    style: const WatchStyle(
      caseShape: CaseShape.cushion,
      caseColorLight: Color(0xFFDDE1E7),
      caseColorDark: Color(0xFF707682),
      bezelType: BezelType.smooth,
      bezelColor: Color(0xFFB9BEC7),
      dialColorCenter: Color(0xFF7BD8D2),
      dialColorEdge: Color(0xFF238F8A),
      indexStyle: IndexStyle.baton,
      indexColor: Color(0xFFF4F8FA),
      handStyle: HandStyle.sword,
      handColor: Color(0xFFF4F8FA),
      accentColor: Color(0xFF1B6E8F),
      strapType: StrapType.metal,
      strapColor: Color(0xFF9AA0A9),
      hasDate: false,
    ),
    reviews: [
      Review(
        author: 'Zara H.',
        rating: 5,
        text: 'The dial really does look like a Multani tile in sunlight.',
        date: DateTime(2026, 10, 27),
      ),
    ],
  ),
  WatchProduct(
    id: 'lm-004',
    brand: 'LAMHA',
    name: 'Ajrak اجرک',
    reference: 'LM-AJR-40',
    price: 5500,
    category: WatchCategory.classic,
    movement: 'Japanese Quartz',
    caliber: 'Japanese quartz, printed Ajrak pattern dial',
    caseSizeMm: 40,
    caseMaterial: 'Stainless Steel, fluted bezel',
    waterResistance: '50 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Steel jubilee bracelet, free Sialkot strap swap',
    description:
        'Inspired by Ajrak star geometry from Sindh. The dial is printed '
        'with an Ajrak pattern in indigo and madder — Sindh\'s oldest '
        'cloth, now a dial. 40 mm, Japanese quartz, fluted bezel. Every '
        'Ajrak ships with free engraving and the Asli Passport.',
    rating: 4.7,
    reviewCount: 289,
    stock: 12,
    isNew: true,
    style: const WatchStyle(
      caseShape: CaseShape.round,
      caseColorLight: Color(0xFFE6E9EE),
      caseColorDark: Color(0xFF7C838E),
      bezelType: BezelType.fluted,
      bezelColor: Color(0xFFCBD0D8),
      dialColorCenter: Color(0xFF24478F),
      dialColorEdge: Color(0xFF0D1A38),
      indexStyle: IndexStyle.baton,
      indexColor: Color(0xFFEFF3E6),
      handStyle: HandStyle.sword,
      handColor: Color(0xFFEFF3E6),
      accentColor: Color(0xFFB03A2E),
      strapType: StrapType.metal,
      strapColor: Color(0xFF8B929D),
      hasDate: true,
      guillocheDial: true,
    ),
    reviews: [
      Review(
        author: 'Sana J.',
        rating: 4.5,
        text: 'Indigo and madder on the wrist — people ask about it daily.',
        date: DateTime(2026, 9, 30),
      ),
    ],
  ),
  WatchProduct(
    id: 'lm-005',
    brand: 'LAMHA',
    name: 'Karakoram قراقرم',
    reference: 'LM-KRK-41',
    price: 6500,
    category: WatchCategory.luxury,
    movement: 'Japanese Quartz',
    caliber: 'Japanese quartz, lume hands, K2 contour caseback',
    caseSizeMm: 41,
    caseMaterial: 'Polished Stainless Steel',
    waterResistance: '50 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Hand-stitched black Sialkot leather, pin buckle',
    description:
        'Inspired by the contour lines of K2. A silvered guilloché dial '
        'with Roman numerals and heat-blue hands, the mountain\'s contour '
        'map engraved on the caseback — where only you will see it. '
        'Japanese quartz, 50 m, lume hands. The premium LAMHA.',
    rating: 4.9,
    reviewCount: 203,
    stock: 8,
    isFeatured: true,
    limitedEdition: true,
    style: const WatchStyle(
      caseShape: CaseShape.round,
      caseColorLight: Color(0xFFE6E9EE),
      caseColorDark: Color(0xFF7C838E),
      bezelType: BezelType.smooth,
      bezelColor: Color(0xFFCBD0D8),
      dialColorCenter: Color(0xFFF6F3EA),
      dialColorEdge: Color(0xFFE6E0D0),
      indexStyle: IndexStyle.roman,
      indexColor: Color(0xFF2A2E38),
      handStyle: HandStyle.dauphine,
      handColor: Color(0xFF1F3F8F),
      accentColor: Color(0xFF1F3F8F),
      strapType: StrapType.leather,
      strapColor: Color(0xFF17181C),
      hasDate: false,
      hasSubdials: true,
      guillocheDial: true,
    ),
    reviews: [
      Review(
        author: 'Hamza I.',
        rating: 5,
        text:
            'Contours of K2, engraved where only you will see. Trekked to '
            'Concordia wearing it.',
        date: DateTime(2026, 8, 21),
      ),
      Review(
        author: 'Mahnoor A.',
        rating: 5,
        text: 'The blue hands over that engraved dial — quietly spectacular.',
        date: DateTime(2026, 11, 15),
      ),
    ],
  ),
  WatchProduct(
    id: 'lm-006',
    brand: 'LAMHA',
    name: 'Rukhsati Set رخصتی',
    reference: 'LM-RKS-PAIR',
    price: 6900,
    category: WatchCategory.luxury,
    movement: 'Japanese Quartz',
    caliber: 'Japanese quartz pair, his and hers',
    caseSizeMm: 36,
    caseMaterial: 'Gold-tone Stainless Steel',
    waterResistance: '30 m',
    powerReserve: '~3 year battery',
    strapDescription: 'Gold-tone president bracelets, keepsake box',
    description:
        'Inspired by the nikah. A pair of watches — his and hers — in '
        'gold over deep green dials, the nikah date and time engraved and '
        'the hands set to that minute, in a keepsake box. The Rs 6,900 '
        'price is for the pair. "Woh lamha. That moment."',
    rating: 4.9,
    reviewCount: 174,
    stock: 6,
    isFeatured: true,
    limitedEdition: true,
    style: const WatchStyle(
      caseShape: CaseShape.round,
      caseColorLight: Color(0xFFF2D98A),
      caseColorDark: Color(0xFFA67C27),
      bezelType: BezelType.fluted,
      bezelColor: Color(0xFFE3BC5E),
      dialColorCenter: Color(0xFF1E6B45),
      dialColorEdge: Color(0xFF07271A),
      indexStyle: IndexStyle.baton,
      indexColor: Color(0xFFF2DD9E),
      handStyle: HandStyle.dauphine,
      handColor: Color(0xFFF2DD9E),
      accentColor: Color(0xFFF2DD9E),
      strapType: StrapType.metal,
      strapColor: Color(0xFFD3AF5E),
      hasDate: true,
    ),
    reviews: [
      Review(
        author: 'Areeba & Taimur',
        rating: 5,
        text:
            'Hands set to 7:42 — our nikah time. We both cried. Woh lamha.',
        date: DateTime(2026, 12, 1),
      ),
    ],
  ),
];
