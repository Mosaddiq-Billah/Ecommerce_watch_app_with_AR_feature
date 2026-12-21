import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/watch.dart';
import '../../providers/app_state.dart';
import '../../services/auth_service.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../../widgets/watch_face.dart';

/// Create a community listing. Instead of uploading photos, sellers design
/// a live render of their watch — case, bezel, dial, hands and strap —
/// and buyers see it ticking in real time.
class AddListingScreen extends StatefulWidget {
  const AddListingScreen({super.key});

  @override
  State<AddListingScreen> createState() => _AddListingScreenState();
}

class _AddListingScreenState extends State<AddListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _reference = TextEditingController();
  final _price = TextEditingController();
  final _caseSize = TextEditingController(text: '40');
  final _material = TextEditingController(text: 'Stainless Steel');
  final _water = TextEditingController(text: '100 m');
  final _strapDesc = TextEditingController(text: 'Leather strap');
  final _description = TextEditingController();
  final _stock = TextEditingController(text: '1');

  WatchCategory _category = WatchCategory.classic;
  String _movement = 'Automatic';
  WatchStyle _style = const WatchStyle();
  bool _busy = false;

  static const _movements = [
    'Automatic', 'Hand-wound', 'Quartz', 'Solar', 'Smart (Hybrid)'
  ];

  static const _caseSwatches = [
    (Color(0xFFD8DCE2), Color(0xFF6E7681), 'Steel'),
    (Color(0xFFF2D98A), Color(0xFFA67C27), 'Gold'),
    (Color(0xFFEFC9A0), Color(0xFF9A6B3F), 'Rose'),
    (Color(0xFF3C4046), Color(0xFF121418), 'Black'),
    (Color(0xFFAEB4BD), Color(0xFF41464E), 'Titanium'),
  ];

  static const _dialSwatches = [
    (Color(0xFF1C2230), Color(0xFF0A0D14), 'Midnight'),
    (Color(0xFF1C4E8F), Color(0xFF081C36), 'Ocean'),
    (Color(0xFF1E6B45), Color(0xFF07271A), 'Emerald'),
    (Color(0xFFEFEADF), Color(0xFFD9D2C2), 'Cream'),
    (Color(0xFFD96A2B), Color(0xFF3A1507), 'Sunset'),
    (Color(0xFF4A2A52), Color(0xFF1C0F20), 'Aubergine'),
    (Color(0xFF101014), Color(0xFF000000), 'Onyx'),
    (Color(0xFF13656B), Color(0xFF062B2E), 'Teal'),
  ];

  static const _strapSwatches = [
    (Color(0xFF3A2416), 'Chocolate'),
    (Color(0xFF17181C), 'Black'),
    (Color(0xFFA9774A), 'Tan'),
    (Color(0xFF1A2440), 'Navy'),
    (Color(0xFF55603E), 'Olive'),
    (Color(0xFF8B929D), 'Steel'),
  ];

  static const _accentSwatches = [
    (Color(0xFFC9A961), 'Gold'),
    (Color(0xFFE05A5A), 'Red'),
    (Color(0xFF5B8DEF), 'Blue'),
    (Color(0xFF39C0C8), 'Cyan'),
    (Color(0xFF59E3A7), 'Mint'),
    (Color(0xFFFF7A3D), 'Orange'),
  ];

  @override
  void dispose() {
    for (final c in [
      _name, _reference, _price, _caseSize, _material, _water, _strapDesc,
      _description, _stock
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _publish() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthService>();
    final app = context.read<AppState>();
    final user = auth.user;
    if (user == null) return;

    setState(() => _busy = true);
    final listing = WatchProduct(
      id: 'cm-${DateTime.now().millisecondsSinceEpoch}',
      brand: app.sellerProfile?.shopName ?? user.displayName,
      name: _name.text.trim(),
      reference: _reference.text.trim().isEmpty
          ? 'COMMUNITY'
          : _reference.text.trim(),
      price: double.tryParse(_price.text.trim()) ?? 0,
      category: _category,
      movement: _movement,
      caliber: _movement,
      caseSizeMm: double.tryParse(_caseSize.text.trim()) ?? 40,
      caseMaterial: _material.text.trim(),
      waterResistance: _water.text.trim(),
      strapDescription: _strapDesc.text.trim(),
      description: _description.text.trim(),
      stock: int.tryParse(_stock.text.trim()) ?? 1,
      isNew: true,
      style: _style,
      sellerId: user.uid,
      sellerName: app.sellerProfile?.shopName ?? user.displayName,
    );
    await app.addListing(listing);
    if (!mounted) return;
    setState(() => _busy = false);
    Navigator.of(context).pop();
    showCvSnack(context, 'Listing published to the community market',
        icon: Icons.storefront_rounded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Listing')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(22),
            children: [
              // ---------- live preview ----------
              Container(
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const RadialGradient(
                    radius: 0.95,
                    colors: [Color(0xFF2B3040), Color(0xFF0E1016)],
                  ),
                  border:
                      Border.all(color: CvColors.gold.withValues(alpha: 0.3)),
                ),
                child: Stack(
                  children: [
                    Center(
                        child: WatchFace(
                            style: _style, size: 150, showStrap: true)),
                    const Positioned(
                      top: 12,
                      left: 14,
                      child: CvBadge('Live render'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Center(
                child: Text(
                  'Buyers see this exact watch — ticking — in the store.',
                  style: TextStyle(color: CvColors.fog, fontSize: 12),
                ),
              ),

              const SizedBox(height: 22),
              Text('Design your watch',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 14),

              _segRow<CaseShape>(
                label: 'Case',
                values: CaseShape.values,
                selected: _style.caseShape,
                labelOf: (v) => v.name,
                onPick: (v) =>
                    setState(() => _style = _style.copyWith(caseShape: v)),
              ),
              _segRow<BezelType>(
                label: 'Bezel',
                values: BezelType.values,
                selected: _style.bezelType,
                labelOf: (v) => v.name,
                onPick: (v) =>
                    setState(() => _style = _style.copyWith(bezelType: v)),
              ),
              _segRow<IndexStyle>(
                label: 'Indices',
                values: IndexStyle.values,
                selected: _style.indexStyle,
                labelOf: (v) => v.name,
                onPick: (v) =>
                    setState(() => _style = _style.copyWith(indexStyle: v)),
              ),
              _segRow<HandStyle>(
                label: 'Hands',
                values: HandStyle.values,
                selected: _style.handStyle,
                labelOf: (v) => v.name,
                onPick: (v) =>
                    setState(() => _style = _style.copyWith(handStyle: v)),
              ),
              _segRow<StrapType>(
                label: 'Strap',
                values: StrapType.values,
                selected: _style.strapType,
                labelOf: (v) => v.name,
                onPick: (v) =>
                    setState(() => _style = _style.copyWith(strapType: v)),
              ),

              _swatchRow(
                label: 'Case metal',
                children: [
                  for (final (light, dark, name) in _caseSwatches)
                    _swatch(
                      colors: [light, dark],
                      selected: _style.caseColorLight == light,
                      tooltip: name,
                      onTap: () => setState(() => _style = _style.copyWith(
                            caseColorLight: light,
                            caseColorDark: dark,
                            bezelColor: _style.bezelType == BezelType.smooth ||
                                    _style.bezelType == BezelType.fluted
                                ? Color.lerp(light, dark, 0.35)
                                : _style.bezelColor,
                          )),
                    ),
                ],
              ),
              _swatchRow(
                label: 'Dial',
                children: [
                  for (final (center, edge, name) in _dialSwatches)
                    _swatch(
                      colors: [center, edge],
                      selected: _style.dialColorCenter == center,
                      tooltip: name,
                      onTap: () => setState(() => _style = _style.copyWith(
                            dialColorCenter: center,
                            dialColorEdge: edge,
                            indexColor: center.computeLuminance() > 0.4
                                ? const Color(0xFF14161C)
                                : const Color(0xFFE8E4D8),
                            handColor: center.computeLuminance() > 0.4
                                ? const Color(0xFF14161C)
                                : const Color(0xFFE8E4D8),
                          )),
                    ),
                ],
              ),
              _swatchRow(
                label: 'Strap color',
                children: [
                  for (final (color, name) in _strapSwatches)
                    _swatch(
                      colors: [color, color],
                      selected: _style.strapColor == color,
                      tooltip: name,
                      onTap: () => setState(
                          () => _style = _style.copyWith(strapColor: color)),
                    ),
                ],
              ),
              _swatchRow(
                label: 'Accent',
                children: [
                  for (final (color, name) in _accentSwatches)
                    _swatch(
                      colors: [color, color],
                      selected: _style.accentColor == color,
                      tooltip: name,
                      onTap: () => setState(
                          () => _style = _style.copyWith(accentColor: color)),
                    ),
                ],
              ),

              Row(
                children: [
                  Expanded(
                    child: _toggle('Date', _style.hasDate,
                        (v) => setState(() =>
                            _style = _style.copyWith(hasDate: v))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _toggle('Chrono', _style.hasSubdials,
                        (v) => setState(() =>
                            _style = _style.copyWith(hasSubdials: v))),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _toggle('Guilloché', _style.guillocheDial,
                        (v) => setState(() =>
                            _style = _style.copyWith(guillocheDial: v))),
                  ),
                ],
              ),

              const SizedBox(height: 28),
              Text('The details',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 14),
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(labelText: 'Model name'),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'Give your watch a name'
                    : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Price (PKR)', prefixText: 'Rs '),
                      validator: (v) {
                        final p = double.tryParse(v?.trim() ?? '');
                        return (p == null || p <= 0)
                            ? 'Enter a valid price'
                            : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Quantity'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return (n == null || n < 1) ? 'Min 1' : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<WatchCategory>(
                initialValue: _category,
                dropdownColor: CvColors.slate,
                decoration: const InputDecoration(labelText: 'Category'),
                items: [
                  for (final c in WatchCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (v) =>
                    setState(() => _category = v ?? _category),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _movement,
                dropdownColor: CvColors.slate,
                decoration: const InputDecoration(labelText: 'Movement'),
                items: [
                  for (final m in _movements)
                    DropdownMenuItem(value: m, child: Text(m)),
                ],
                onChanged: (v) =>
                    setState(() => _movement = v ?? _movement),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _caseSize,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Case size', suffixText: 'mm'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _water,
                      decoration: const InputDecoration(
                          labelText: 'Water resistance'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _material,
                decoration:
                    const InputDecoration(labelText: 'Case material'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reference,
                decoration: const InputDecoration(
                    labelText: 'Reference number (optional)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _strapDesc,
                decoration:
                    const InputDecoration(labelText: 'Strap description'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _description,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  alignLabelWithHint: true,
                  hintText:
                      'Condition, history, service record, what makes it special…',
                ),
                validator: (v) => (v == null || v.trim().length < 20)
                    ? 'Tell buyers more (at least 20 characters)'
                    : null,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _busy ? null : _publish,
                icon: _busy
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5))
                    : const Icon(Icons.rocket_launch_rounded, size: 18),
                label: const Text('PUBLISH LISTING'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _segRow<T>({
    required String label,
    required List<T> values,
    required T selected,
    required String Function(T) labelOf,
    required ValueChanged<T> onPick,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(label,
                  style:
                      const TextStyle(color: CvColors.fog, fontSize: 13)),
            ),
          ),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in values)
                  ChoiceChip(
                    label: Text(labelOf(v)),
                    selected: v == selected,
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontSize: 12.5,
                      color: v == selected
                          ? const Color(0xFF14110A)
                          : CvColors.ivory,
                      fontWeight:
                          v == selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    onSelected: (_) => onPick(v),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _swatchRow({required String label, required List<Widget> children}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 70,
            child: Text(label,
                style: const TextStyle(color: CvColors.fog, fontSize: 13)),
          ),
          Expanded(child: Wrap(spacing: 10, runSpacing: 10, children: children)),
        ],
      ),
    );
  }

  Widget _swatch({
    required List<Color> colors,
    required bool selected,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            border: Border.all(
              color: selected ? CvColors.gold : CvColors.line,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: selected
              ? const Icon(Icons.check_rounded,
                  size: 16, color: CvColors.goldBright)
              : null,
        ),
      ),
    );
  }

  Widget _toggle(String label, bool value, ValueChanged<bool> onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: value
              ? CvColors.gold.withValues(alpha: 0.15)
              : CvColors.graphite,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: value ? CvColors.gold : CvColors.line),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              color: value ? CvColors.gold : CvColors.fog,
              fontWeight: value ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
