// Runs the shared cross-SDK contract cases against this package.
//
// This file uses nothing but the package itself and dart:convert, so the same
// code runs under `dart test` on the VM, in a browser, and inside a Flutter
// application on a device (example/flutter_app/integration_test).

import 'dart:convert';

import 'package:tanzania_geo/tanzania_geo.dart';

import 'contract.g.dart';

/// Contract operation names and the method each one is implemented by.
const Map<String, String> operations = {
  'get_regions': 'getRegions',
  'get_region_by_id': 'getRegionById',
  'get_region_by_name': 'getRegionByName',
  'search_regions': 'searchRegions',
  'get_districts': 'getDistricts',
  'get_district_by_id': 'getDistrictById',
  'get_district_by_name': 'getDistrictByName',
  'get_districts_by_region': 'getDistrictsByRegion',
  'search_districts': 'searchDistricts',
  'get_wards': 'getWards',
  'get_ward_by_id': 'getWardById',
  'get_ward_by_name': 'getWardByName',
  'get_wards_by_district': 'getWardsByDistrict',
  'get_wards_by_region': 'getWardsByRegion',
  'search_wards': 'searchWards',
  'get_all_locations': 'getAllLocations',
  'get_location_by_id': 'getLocationById',
  'get_parent': 'getParent',
  'get_children': 'getChildren',
  'get_location_hierarchy': 'getLocationHierarchy',
  'search_locations': 'searchLocations',
  'get_dataset_info': 'getDatasetInfo',
  'search_key': 'searchKey',
};

/// One contract case: an operation, its arguments and the expected outcome.
typedef ContractCase = ({
  String op,
  Map<String, Object?> args,
  Map<String, Object?> expect,
});

/// Every case, decoded.
List<ContractCase> contractCases() => [
      for (final line in fixtureCases)
        if (jsonDecode(line)
            case {
              'op': final String op,
              'args': final Map<String, Object?> args,
              'expect': final Map<String, Object?> expect,
            })
          (op: op, args: args, expect: expect)
        else
          throw FormatException('not a contract case', line),
    ];

/// A short name for a case, unique within the fixtures.
String describe(ContractCase c) => '${c.op} ${jsonEncode(c.args)}';

/// Calls the method that implements contract operation [op] with the
/// arguments [a], named as in the fixtures.
Object? callOperation(String op, Map<String, Object?> a) {
  String text(String name) => a[name] as String;
  final within = a['within'] as String?;
  final limit = a['limit'] as int?;
  final fuzzy = (a['fuzzy'] as bool?) ?? false;
  return switch (op) {
    'get_regions' => TanzaniaGeo.getRegions(),
    'get_region_by_id' => TanzaniaGeo.getRegionById(text('id')),
    'get_region_by_name' => TanzaniaGeo.getRegionByName(text('name')),
    'search_regions' => TanzaniaGeo.searchRegions(text('query'),
        within: within, limit: limit, fuzzy: fuzzy),
    'get_districts' => TanzaniaGeo.getDistricts(),
    'get_district_by_id' => TanzaniaGeo.getDistrictById(text('id')),
    'get_district_by_name' =>
      TanzaniaGeo.getDistrictByName(text('name'), within: within),
    'get_districts_by_region' =>
      TanzaniaGeo.getDistrictsByRegion(text('region_id')),
    'search_districts' => TanzaniaGeo.searchDistricts(text('query'),
        within: within, limit: limit, fuzzy: fuzzy),
    'get_wards' => TanzaniaGeo.getWards(),
    'get_ward_by_id' => TanzaniaGeo.getWardById(text('id')),
    'get_ward_by_name' =>
      TanzaniaGeo.getWardByName(text('name'), within: within),
    'get_wards_by_district' =>
      TanzaniaGeo.getWardsByDistrict(text('district_id')),
    'get_wards_by_region' => TanzaniaGeo.getWardsByRegion(text('region_id')),
    'search_wards' => TanzaniaGeo.searchWards(text('query'),
        within: within, limit: limit, fuzzy: fuzzy),
    'get_all_locations' => TanzaniaGeo.getAllLocations(),
    'get_location_by_id' => TanzaniaGeo.getLocationById(text('id')),
    'get_parent' => TanzaniaGeo.getParent(text('id')),
    'get_children' => TanzaniaGeo.getChildren(text('id')),
    'get_location_hierarchy' => TanzaniaGeo.getLocationHierarchy(text('id')),
    'search_locations' => TanzaniaGeo.searchLocations(text('query'),
        within: within, limit: limit, fuzzy: fuzzy),
    'get_dataset_info' => TanzaniaGeo.getDatasetInfo(),
    'search_key' => TanzaniaGeo.searchKey(text('value')),
    _ => throw UnsupportedError('no such contract operation: $op'),
  };
}

/// Runs one case and reduces the outcome to the form the fixtures record.
Map<String, Object?> observe(ContractCase c) {
  // `limit` is declared `int?`, so a value such as 1.5 cannot be passed at
  // all: the compiler refuses it. That refusal is this language's "invalid
  // argument" for the one fixture that tries.
  final limit = c.args['limit'];
  if (limit != null && limit is! int) return {'error': 'invalid_argument'};

  final Object? result;
  try {
    result = callOperation(c.op, c.args);
  } on AmbiguousNameException catch (e) {
    return {
      'error': 'ambiguous_name',
      'ids': [for (final match in e.matches) match.id],
    };
  } on ArgumentError {
    return {'error': 'invalid_argument'};
  }
  if (c.expect.containsKey('value')) {
    if (result is DatasetInfo) {
      // contract_version is not part of contract 1.0.0's get_dataset_info.
      return {'value': result.toJson()..remove('contract_version')};
    }
    return {'value': result};
  }
  if (c.expect.containsKey('id')) {
    return {'id': (result as Location?)?.id};
  }
  return {
    'ids': result == null
        ? null
        : [for (final record in result as List<Location>) record.id],
  };
}

/// Whether two decoded JSON values are equal, at every depth.
bool jsonEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && jsonEquals(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!jsonEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// Runs every case and returns a description of each one that failed. An
/// empty list means the package conforms.
List<String> runContract() => [
      for (final c in contractCases())
        if (!jsonEquals(observe(c), c.expect))
          '${describe(c)}: expected ${jsonEncode(c.expect)}, '
              'got ${jsonEncode(observe(c))}',
    ];
