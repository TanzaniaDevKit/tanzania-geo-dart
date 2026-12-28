// An address form and a place search built on tanzania_geo.
//
// Everything here is synchronous: the data is inside the package, so there is
// no loading state, no FutureBuilder and no error state to design.

import 'package:material_ui/material_ui.dart';
import 'package:tanzania_geo/tanzania_geo.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'tanzania_geo example',
      theme: ThemeData(colorSchemeSeed: Colors.teal),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String? _wardId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tanzania address')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AddressForm(
              onChanged: (wardId) => setState(() => _wardId = wardId),
            ),
            const SizedBox(height: 12),
            SelectedAddress(wardId: _wardId),
            const Divider(height: 40),
            const PlaceSearch(),
          ],
        ),
      ),
    );
  }
}

/// Three dependent dropdowns: region, then district, then ward.
///
/// Reports the identifier of the chosen ward, or `null` while the choice is
/// incomplete. The identifier is what an application should store.
class AddressForm extends StatefulWidget {
  const AddressForm({super.key, required this.onChanged});

  final ValueChanged<String?> onChanged;

  @override
  State<AddressForm> createState() => _AddressFormState();
}

class _AddressFormState extends State<AddressForm> {
  final List<Region> _regions = TanzaniaGeo.getRegions();
  String? _regionId;
  String? _districtId;
  String? _wardId;

  void _choose({String? regionId, String? districtId, String? wardId}) {
    setState(() {
      _regionId = regionId;
      _districtId = districtId;
      _wardId = wardId;
    });
    widget.onChanged(wardId);
  }

  @override
  Widget build(BuildContext context) {
    final regionId = _regionId;
    final districtId = _districtId;
    final districts = regionId == null
        ? const <District>[]
        : TanzaniaGeo.getDistrictsByRegion(regionId);
    final wards = districtId == null
        ? const <Ward>[]
        : TanzaniaGeo.getWardsByDistrict(districtId);

    return Column(
      children: [
        _LocationDropdown(
          key: const Key('region'),
          label: 'Region',
          options: _regions,
          selectedId: regionId,
          onChanged: (id) => _choose(regionId: id),
        ),
        const SizedBox(height: 12),
        _LocationDropdown(
          // A new key when the parent changes gives the field a fresh state.
          key: Key('district-of-$regionId'),
          label: 'District',
          options: districts,
          selectedId: districtId,
          onChanged: (id) => _choose(regionId: regionId, districtId: id),
        ),
        const SizedBox(height: 12),
        _LocationDropdown(
          key: Key('ward-of-$districtId'),
          label: 'Ward',
          options: wards,
          selectedId: _wardId,
          onChanged: (id) =>
              _choose(regionId: regionId, districtId: districtId, wardId: id),
        ),
      ],
    );
  }
}

class _LocationDropdown extends StatelessWidget {
  const _LocationDropdown({
    super.key,
    required this.label,
    required this.options,
    required this.selectedId,
    required this.onChanged,
  });

  final String label;
  final List<Location> options;
  final String? selectedId;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedId,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      // No options yet: the field is shown disabled.
      onChanged: options.isEmpty ? null : onChanged,
      items: [
        for (final option in options)
          DropdownMenuItem(value: option.id, child: Text(option.name)),
      ],
    );
  }
}

/// Shows a stored ward identifier as an address a person can read.
class SelectedAddress extends StatelessWidget {
  const SelectedAddress({super.key, required this.wardId});

  final String? wardId;

  @override
  Widget build(BuildContext context) {
    final wardId = this.wardId;
    // Null for an identifier that is not in this dataset version.
    final path = wardId == null
        ? null
        : TanzaniaGeo.getLocationHierarchy(wardId);
    if (wardId == null || path == null) {
      return const Text('Choose a region, a district and a ward.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          path.reversed.map((location) => location.name).join(', '),
          key: const Key('address'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        Text('Stored as $wardId', key: const Key('stored-id')),
      ],
    );
  }
}

/// A search box over every region, district and ward.
class PlaceSearch extends StatefulWidget {
  const PlaceSearch({super.key});

  @override
  State<PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState extends State<PlaceSearch> {
  List<Location> _results = const [];

  void _search(String query) {
    setState(() {
      // Always pass a limit: "ma" alone matches hundreds of places.
      _results = TanzaniaGeo.searchLocations(query, limit: 8, fuzzy: true);
    });
  }

  /// "Ward in Arumeru, Arusha", "District in Arusha" or "Region".
  static String _describe(Location location) {
    final label = switch (location) {
      Region() => 'Region',
      District() => 'District',
      Ward() => 'Ward',
    };
    final above = TanzaniaGeo.getLocationHierarchy(location.id)!.reversed
        .skip(1)
        .map((parent) => parent.name);
    return above.isEmpty ? label : '$label in ${above.join(', ')}';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextField(
          key: const Key('search'),
          decoration: const InputDecoration(
            labelText: 'Search any place',
            prefixIcon: Icon(Icons.search),
            border: OutlineInputBorder(),
          ),
          onChanged: _search,
        ),
        for (final result in _results)
          ListTile(
            key: Key('result-${result.id}'),
            title: Text(result.name),
            subtitle: Text(_describe(result)),
          ),
      ],
    );
  }
}
