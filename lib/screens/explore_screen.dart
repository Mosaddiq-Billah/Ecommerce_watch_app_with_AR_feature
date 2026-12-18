import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/watch.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum SortMode { relevance, priceLow, priceHigh, rating, newest }

extension on SortMode {
  String get label => switch (this) {
        SortMode.relevance => 'Relevance',
        SortMode.priceLow => 'Price: low to high',
        SortMode.priceHigh => 'Price: high to low',
        SortMode.rating => 'Top rated',
        SortMode.newest => 'Newest',
      };
}

class ExploreScreen extends StatefulWidget {
  final WatchCategory? initialCategory;
  const ExploreScreen({super.key, this.initialCategory});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _search = TextEditingController();
  WatchCategory? _category;
  SortMode _sort = SortMode.relevance;
  RangeValues _priceRange = const RangeValues(0, 25000);
  bool _communityOnly = false;

  @override
  void initState() {
    super.initState();
    _category = widget.initialCategory;
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<WatchProduct> _filter(List<WatchProduct> all) {
    final q = _search.text.trim().toLowerCase();
    var list = all.where((w) {
      if (_category != null && w.category != _category) return false;
      if (_communityOnly && !w.isCommunityListing) return false;
      if (w.price < _priceRange.start || w.price > _priceRange.end) {
        return false;
      }
      if (q.isNotEmpty &&
          !'${w.brand} ${w.name} ${w.reference} ${w.caseMaterial} ${w.movement}'
              .toLowerCase()
              .contains(q)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case SortMode.priceLow:
        list.sort((a, b) => a.price.compareTo(b.price));
      case SortMode.priceHigh:
        list.sort((a, b) => b.price.compareTo(a.price));
      case SortMode.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
      case SortMode.newest:
        list.sort((a, b) => (b.isNew ? 1 : 0).compareTo(a.isNew ? 1 : 0));
      case SortMode.relevance:
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final results = _filter(app.catalog);
    final standalone = Navigator.of(context).canPop();

    return Scaffold(
      appBar: standalone ? AppBar(title: const Text('Explore')) : null,
      body: SafeArea(
        child: Column(
          children: [
            // search + filter row
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search brand, model, reference…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _search.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close_rounded),
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: CvColors.gold,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.tune_rounded,
                          color: Color(0xFF14110A)),
                      onPressed: _openFilters,
                    ),
                  ),
                ],
              ),
            ),
            // category chips
            SizedBox(
              height: 54,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                scrollDirection: Axis.horizontal,
                children: [
                  _chip('All', _category == null,
                      () => setState(() => _category = null)),
                  for (final c in WatchCategory.values)
                    _chip(c.label, _category == c,
                        () => setState(() => _category = c)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text('${results.length} timepieces',
                      style:
                          const TextStyle(color: CvColors.fog, fontSize: 12)),
                  const Spacer(),
                  Text(_sort.label,
                      style: const TextStyle(
                          color: CvColors.gold, fontSize: 12)),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.search_off_rounded,
                              color: CvColors.fog, size: 48),
                          SizedBox(height: 12),
                          Text('No watches match your filters',
                              style: TextStyle(color: CvColors.fog)),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 230,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        childAspectRatio: 0.72,
                      ),
                      itemCount: results.length,
                      itemBuilder: (_, i) => WatchCard(
                          watch: results[i], width: double.infinity),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? const Color(0xFF14110A) : CvColors.ivory,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
        onSelected: (_) => onTap(),
      ),
    );
  }

  void _openFilters() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        var range = _priceRange;
        var sort = _sort;
        var community = _communityOnly;
        return StatefulBuilder(
          builder: (context, setSheet) => Padding(
            padding: EdgeInsets.fromLTRB(
                24, 24, 24, 24 + MediaQuery.of(context).viewInsets.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Refine',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 20),
                Text(
                  'Price   ${money.format(range.start)} – ${money.format(range.end)}',
                  style: const TextStyle(color: CvColors.ivory),
                ),
                RangeSlider(
                  values: range,
                  min: 0,
                  max: 25000,
                  divisions: 50,
                  onChanged: (v) => setSheet(() => range = v),
                ),
                const SizedBox(height: 10),
                const Text('Sort by', style: TextStyle(color: CvColors.ivory)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final m in SortMode.values)
                      ChoiceChip(
                        label: Text(m.label),
                        selected: sort == m,
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          color: sort == m
                              ? const Color(0xFF14110A)
                              : CvColors.ivory,
                        ),
                        onSelected: (_) => setSheet(() => sort = m),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: CvColors.gold,
                  title: const Text('Community listings only',
                      style: TextStyle(color: CvColors.ivory, fontSize: 15)),
                  value: community,
                  onChanged: (v) => setSheet(() => community = v),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _priceRange = range;
                      _sort = sort;
                      _communityOnly = community;
                    });
                    Navigator.pop(context);
                  },
                  child: const Text('APPLY FILTERS'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
