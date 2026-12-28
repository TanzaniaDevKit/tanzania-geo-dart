/// Decodes the embedded data on first use and keeps the indexes the API needs.
///
/// Every top-level variable here is initialised lazily, the first time it is
/// read, so a program that only lists regions never builds the 4,080 ward
/// objects.
library;

import 'generated/data.g.dart' as data;
import 'models.dart';
import 'normalize.dart';

/// One level, in name order, with the lookups the API needs.
final class Index<T extends Location> {
  Index._(this.records, this.keys, this.byId);

  /// Records in name order. Unmodifiable.
  final List<T> records;

  /// `keys[i]` is the search key of `records[i]`. Unmodifiable.
  final List<String> keys;

  /// Records by identifier.
  final Map<String, T> byId;
}

/// Splits an encoded group into (id, name) pairs. See tool/generate_data.dart.
///
/// A group is `TAIL|Name` records joined by `;`. The identifier is [prefix]
/// followed by TAIL, unless TAIL starts with `=`, in which case the rest of it
/// is the whole identifier: that is how an identifier that no longer follows
/// its parent's (after a rename, say) is stored.
Iterable<(String, String)> decodeGroup(String group, String prefix) sync* {
  if (group.isEmpty) return;
  for (final entry in group.split(';')) {
    final bar = entry.indexOf('|');
    final tail = entry.substring(0, bar);
    yield (
      tail.startsWith('=') ? tail.substring(1) : '$prefix$tail',
      entry.substring(bar + 1),
    );
  }
}

/// Puts records in name order: by search key, then by identifier.
///
/// Both are compared by UTF-16 code unit. Search keys are ASCII by
/// construction, and the generator refuses an identifier that is not, so this
/// is the code point order the API contract asks for.
Index<T> _index<T extends Location>(List<T> stored) {
  final keys = [for (final record in stored) searchKey(record.name)];
  final order = List<int>.generate(stored.length, (i) => i)
    ..sort((a, b) {
      final byKey = keys[a].compareTo(keys[b]);
      return byKey != 0 ? byKey : stored[a].id.compareTo(stored[b].id);
    });
  return Index._(
    List.unmodifiable([for (final i in order) stored[i]]),
    List.unmodifiable([for (final i in order) keys[i]]),
    {for (final record in stored) record.id: record},
  );
}

Map<String, List<T>> _group<T extends Location>(
  List<T> records,
  String Function(T) keyOf,
) {
  final groups = <String, List<T>>{};
  for (final record in records) {
    (groups[keyOf(record)] ??= []).add(record);
  }
  return groups;
}

// Records in the order they are stored: by parent, then by identifier.

final List<Region> _storedRegions = [
  for (final (id, name) in decodeGroup(data.regionData, 'TZ-REG-'))
    Region(id: id, name: name),
];

final List<District> _storedDistricts = [
  for (var i = 0; i < _storedRegions.length; i++)
    for (final (id, name) in decodeGroup(
      data.districtData[i],
      'TZ-DIS-${_storedRegions[i].id.substring(7)}-',
    ))
      District(id: id, name: name, regionId: _storedRegions[i].id),
];

List<Ward> _loadWards() => [
      for (var i = 0; i < _storedDistricts.length; i++)
        for (final (id, name) in decodeGroup(
          data.wardData[i],
          'TZ-WRD-${_storedDistricts[i].id.substring(7)}-',
        ))
          Ward(
            id: id,
            name: name,
            districtId: _storedDistricts[i].id,
            regionId: _storedDistricts[i].regionId,
          ),
    ];

/// All regions.
final Index<Region> regions = _index(_storedRegions);

/// All districts.
final Index<District> districts = _index(_storedDistricts);

/// All wards.
final Index<Ward> wards = _index(_loadWards());

final Map<String, List<District>> _districtsOfRegion =
    _group(districts.records, (district) => district.regionId);

final Map<String, List<Ward>> _wardsOfDistrict =
    _group(wards.records, (ward) => ward.districtId);

final Map<String, List<Ward>> _wardsOfRegion =
    _group(wards.records, (ward) => ward.regionId);

/// The districts of a region, in name order. Not to be modified.
List<District> districtsIn(String regionId) =>
    _districtsOfRegion[regionId] ?? const [];

/// The wards of a district, in name order. Not to be modified.
List<Ward> wardsInDistrict(String districtId) =>
    _wardsOfDistrict[districtId] ?? const [];

/// The wards of every district of a region, in name order. Not to be modified.
List<Ward> wardsInRegion(String regionId) =>
    _wardsOfRegion[regionId] ?? const [];

/// The record of any level with this identifier, or `null`.
Location? locationById(String id) =>
    regions.byId[id] ?? districts.byId[id] ?? wards.byId[id];
