// A tour of the package in plain Dart. Run it with:
//
//     dart run example/main.dart
//
// For a Flutter address form built on the same calls, see example/flutter_app.

// An example prints its results.
// ignore_for_file: avoid_print

import 'dart:convert';

import 'package:tanzania_geo/tanzania_geo.dart';

void main() {
  // --- Dependent dropdowns: region, then district, then ward. -----------------
  final regions = TanzaniaGeo.getRegions();
  print('${regions.length} regions, from ${regions.first.name} '
      'to ${regions.last.name}');

  final districts = TanzaniaGeo.getDistrictsByRegion('TZ-REG-ARUSHA');
  print('Districts of Arusha: ${districts.map((d) => d.name).join(', ')}');

  final wards = TanzaniaGeo.getWardsByDistrict('TZ-DIS-ARUSHA-ARUMERU');
  print('Arumeru has ${wards.length} wards; the first is ${wards.first.name}');

  // --- Store the identifier, show the names. ----------------------------------
  const storedWardId = 'TZ-WRD-ARUSHA-ARUMERU-AKHERI';
  final path = TanzaniaGeo.getLocationHierarchy(storedWardId);
  if (path != null) {
    print('Address: ${path.reversed.map((l) => l.name).join(', ')}');
  }

  // --- Search, best match first. -----------------------------------------------
  for (final hit in TanzaniaGeo.searchLocations('Morogoro', limit: 3)) {
    print('  ${hit.level.name}: ${hit.name} (${hit.id})');
  }

  // A typing mistake is forgiven when `fuzzy` is on.
  final guess =
      TanzaniaGeo.searchLocations('kilimanjro', fuzzy: true, limit: 1);
  print('Did you mean ${guess.single.name}?');

  // Only inside one region.
  final inDar =
      TanzaniaGeo.searchWards('kariakoo', within: 'TZ-REG-DAR-ES-SALAAM');
  print('Found ${inDar.single.name} in district ${inDar.single.districtId}');

  // --- A ward name alone is rarely enough. -------------------------------------
  try {
    TanzaniaGeo.getWardByName('Majengo');
  } on AmbiguousNameException catch (e) {
    print('${e.matches.length} wards are called Majengo');
  }
  final majengo =
      TanzaniaGeo.getWardByName('Majengo', within: 'TZ-DIS-TANGA-TANGA');
  print('The one in Tanga is ${majengo?.id}');

  // --- The three record types. --------------------------------------------------
  for (final location in path ?? const <Location>[]) {
    final description = switch (location) {
      Region() => 'a region',
      District(:final regionId) => 'a district of $regionId',
      Ward(:final districtId) => 'a ward of $districtId',
    };
    print('${location.name} is $description');
  }

  // --- JSON, with the field names of the canonical dataset. ---------------------
  print(jsonEncode(TanzaniaGeo.getRegionById('TZ-REG-ARUSHA')));

  // --- What data is this? --------------------------------------------------------
  final info = TanzaniaGeo.getDatasetInfo();
  print('tanzania_geo ${TanzaniaGeo.version}, dataset ${info.datasetVersion}: '
      '${info.recordCounts.wards} wards');
}
