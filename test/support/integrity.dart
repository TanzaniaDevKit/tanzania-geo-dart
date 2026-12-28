// Rebuilds the canonical JSON file of each level from the records this
// package returns, and compares its SHA-256 with the checksum the dataset was
// released with. Equal checksums mean the embedded data is the canonical data,
// byte for byte.
//
// Like contract_runner.dart, this runs anywhere: under `dart test`, in a
// browser, and on a device inside the Flutter example.

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:tanzania_geo/src/generated/data.g.dart' as data;
import 'package:tanzania_geo/tanzania_geo.dart';

/// One record as a line of the canonical JSON files, which are written by
/// Python's `json.dumps(record, ensure_ascii=False)`: `", "` between fields
/// and `": "` after each name.
String canonicalLine(Location record) {
  final fields = record.toJson().entries.map(
        (field) => '${jsonEncode(field.key)}: ${jsonEncode(field.value)}',
      );
  return '{${fields.join(', ')}}';
}

/// A whole canonical file: records in identifier order, one per line.
String canonicalFile(List<Location> records) {
  final sorted = [...records]..sort((a, b) => a.id.compareTo(b.id));
  return '[\n${sorted.map(canonicalLine).join(',\n')}\n]\n';
}

/// SHA-256 of [text] encoded as UTF-8, in hexadecimal.
String sha256Of(String text) => sha256.convert(utf8.encode(text)).toString();

/// The canonical files and the calls that must reproduce them.
final Map<String, List<Location> Function()> levels = {
  'regions.json': TanzaniaGeo.getRegions,
  'districts.json': TanzaniaGeo.getDistricts,
  'wards.json': TanzaniaGeo.getWards,
};

/// The checksum each canonical file was released with.
String expectedSha256(String file) => data.canonicalSha256[file]!;

/// Names of the files whose rebuilt checksum is wrong. Empty means intact.
List<String> corruptedFiles() => [
      for (final MapEntry(key: file, value: load) in levels.entries)
        if (sha256Of(canonicalFile(load())) != expectedSha256(file)) file,
    ];
