// Generate the Dart sources that embed the vendored dataset.
//
//     dart run tool/generate_data.dart           write the files
//     dart run tool/generate_data.dart --check   fail if a committed file is stale
//
// Two files are written, both from ./data and nothing else:
//
//   lib/src/generated/data.g.dart     the dataset, as string constants
//   test/support/contract.g.dart      the shared contract cases, so that the
//                                     tests can run in a browser, where there
//                                     is no file system
//
// Encoding. Each level is stored as strings of `TAIL|Name` records joined by
// `;`. A record's identifier is its parent-derived prefix followed by TAIL:
//
//     region    TZ-REG-<TAIL>
//     district  TZ-DIS-<region id after "TZ-REG-">-<TAIL>
//     ward      TZ-WRD-<district id after "TZ-DIS-">-<TAIL>
//
// Identifiers are frozen and may stop following that pattern after a rename,
// so any identifier that does not fit is stored whole as `=<full id>`. The
// decoder in lib/src/store.dart reverses this, and test/data_test.dart proves
// the round trip byte for byte against the canonical checksums.
//
// This is the same encoding the JavaScript and Python SDKs use.

import 'dart:convert';
import 'dart:io';

final String root = File.fromUri(Platform.script).parent.parent.path;

Never fail(String message) {
  stderr.writeln('generated: $message');
  exit(1);
}

Object? read(String name) =>
    jsonDecode(File('$root/data/$name').readAsStringSync());

List<Map<String, Object?>> records(String name) =>
    (read(name) as List<Object?>).cast<Map<String, Object?>>();

/// A single-quoted Dart string literal. Everything outside printable ASCII is
/// written as an escape, so the generated files are plain ASCII.
String literal(String value) {
  final out = StringBuffer("'");
  for (final rune in value.runes) {
    if (rune == 0x27 || rune == 0x5C || rune == 0x24) {
      out
        ..write(r'\')
        ..writeCharCode(rune);
    } else if (rune < 0x20 || rune > 0x7E) {
      out.write('\\u{${rune.toRadixString(16).toUpperCase()}}');
    } else {
      out.writeCharCode(rune);
    }
  }
  out.write("'");
  return out.toString();
}

String listOf(Iterable<String> items) =>
    '[\n${items.map((item) => '  ${literal(item)},\n').join()}]';

String encode(Map<String, Object?> record, String prefix) {
  final id = record['id'] as String;
  final name = record['name'] as String;
  if (id.contains(RegExp('[|;]')) || name.contains(RegExp('[|;]'))) {
    fail('$id / $name contains a reserved character');
  }
  if (id.startsWith('=')) fail("$id starts with '='");
  // The library compares identifiers by UTF-16 code unit. That equals the
  // contract's code point order only while identifiers stay in this alphabet.
  if (!RegExp(r'^[A-Z0-9-]+$').hasMatch(id)) {
    fail('$id is not made of A-Z, 0-9 and "-"');
  }
  final tail = id.startsWith(prefix) ? id.substring(prefix.length) : '=$id';
  return '$tail|$name';
}

String renderData() {
  final regions = records('regions.json');
  final districts = records('districts.json');
  final wards = records('wards.json');
  final dataset = read('dataset.json') as Map<String, Object?>;
  final contract = read('contract.json') as Map<String, Object?>;
  final fold = ((read('search-fold.json') as Map<String, Object?>)['map']
          as Map<String, Object?>)
      .cast<String, String>();
  final checksums = dataset['files'] as Map<String, Object?>;

  final districtsOf = <String, List<Map<String, Object?>>>{};
  for (final district in districts) {
    districtsOf
        .putIfAbsent(district['region_id'] as String, () => [])
        .add(district);
  }
  final wardsOf = <String, List<Map<String, Object?>>>{};
  for (final ward in wards) {
    wardsOf.putIfAbsent(ward['district_id'] as String, () => []).add(ward);
  }

  final regionData = regions.map((r) => encode(r, 'TZ-REG-')).join(';');
  final districtOrder = <Map<String, Object?>>[];
  final districtData = <String>[];
  for (final region in regions) {
    final id = region['id'] as String;
    final group = districtsOf[id] ?? const [];
    districtOrder.addAll(group);
    final prefix = 'TZ-DIS-${id.substring(7)}-';
    districtData.add(group.map((d) => encode(d, prefix)).join(';'));
  }
  final wardData = <String>[];
  var wardCount = 0;
  for (final district in districtOrder) {
    final id = district['id'] as String;
    final group = wardsOf[id] ?? const [];
    wardCount += group.length;
    final prefix = 'TZ-WRD-${id.substring(7)}-';
    wardData.add(group.map((w) => encode(w, prefix)).join(';'));
  }
  if (districtOrder.length != districts.length) {
    fail('a district has no region');
  }
  if (wardCount != wards.length) fail('a ward has no district');

  final foldEntries = fold.entries.map((entry) {
    if (entry.key.length != 1) {
      fail('fold key ${entry.key} is not one code unit');
    }
    final code = entry.key.codeUnitAt(0).toRadixString(16).toUpperCase();
    // Lower-cased here, so that folding and step 3 of the search key are one lookup.
    final replacement = entry.value.replaceAllMapped(
      RegExp('[A-Z]'),
      (match) => String.fromCharCode(match[0]!.codeUnitAt(0) + 32),
    );
    if (!RegExp(r'^[a-z]+$').hasMatch(replacement)) {
      fail('fold replacement for U+$code is not made of letters');
    }
    return '  0x$code: ${literal(replacement)},\n';
  }).join();

  String checksum(String file) =>
      (checksums['data/generated/$file'] as Map<String, Object?>)['sha256']
          as String;

  return '''
// GENERATED by tool/generate_data.dart from dataset ${dataset['dataset_version']}. Do not edit.

/// Version of the canonical TanzaniaGeo dataset embedded below.
const String datasetVersion = ${literal(dataset['dataset_version'] as String)};

/// Version of the record schema.
const String schemaVersion = ${literal(dataset['schema_version'] as String)};

/// Version of the cross-SDK API contract the vendored fixtures belong to.
const String contractVersion = ${literal(contract['contract_version'] as String)};

/// Number of regions.
const int regionCount = ${regions.length};

/// Number of districts.
const int districtCount = ${districts.length};

/// Number of wards.
const int wardCount = ${wards.length};

/// SHA-256 of the canonical JSON file of each level, from the dataset's own
/// metadata. The tests rebuild each file from the decoded records and compare.
const Map<String, String> canonicalSha256 = {
  'regions.json':
      ${literal(checksum('regions.json'))},
  'districts.json':
      ${literal(checksum('districts.json'))},
  'wards.json':
      ${literal(checksum('wards.json'))},
};

/// Accented Latin letters (by UTF-16 code unit) and their lower-case ASCII
/// replacements: steps 2 and 3 of the search key.
const Map<int, String> fold = {
$foldEntries};

/// All regions, in identifier order.
const String regionData =
    ${literal(regionData)};

/// Districts: one string per region, in region order.
const List<String> districtData = ${listOf(districtData)};

/// Wards: one string per district, in district order.
const List<String> wardData = ${listOf(wardData)};
''';
}

String renderContract() {
  final contract = read('contract.json') as Map<String, Object?>;
  final cases = (contract['cases'] as List<Object?>).map(jsonEncode);
  return '''
// GENERATED by tool/generate_data.dart from data/contract.json. Do not edit.
//
// The shared cross-SDK contract cases, one JSON document per string, embedded
// so that the tests run wherever Dart runs.

const String fixtureContractVersion = ${literal(contract['contract_version'] as String)};

const String fixtureDatasetVersion = ${literal(contract['dataset_version'] as String)};

const int fixtureCaseCount = ${contract['case_count']};

const List<String> fixtureCases = ${listOf(cases)};
''';
}

void main(List<String> arguments) {
  final files = {
    'lib/src/generated/data.g.dart': renderData(),
    'test/support/contract.g.dart': renderContract(),
  };
  final check = arguments.contains('--check');
  for (final entry in files.entries) {
    final target = File('$root/${entry.key}');
    if (check) {
      if (!target.existsSync() || target.readAsStringSync() != entry.value) {
        fail('${entry.key} is stale; run `dart run tool/generate_data.dart`');
      }
    } else {
      target.parent.createSync(recursive: true);
      target.writeAsStringSync(entry.value);
    }
    stdout.writeln(
      'generated: ${entry.key} ${check ? 'is current' : 'written'} '
      '(${utf8.encode(entry.value).length} bytes)',
    );
  }
}
