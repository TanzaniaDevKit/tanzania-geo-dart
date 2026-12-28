// Vendor one release of the canonical dataset into ./data and verify it.
//
//     dart run tool/sync_data.dart            copy from the data repository, verifying checksums
//     dart run tool/sync_data.dart --verify   verify the vendored copy only (used in CI)
//
// The data repository is ../tanzania-geo-data, or $TANZANIA_GEO_DATA_DIR.
// Nothing in ./data is ever edited by hand: corrections are made in the data
// repository and arrive here through this script.

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Vendored name -> path in the data repository.
const datasetFiles = {
  'regions.json': 'data/generated/regions.json',
  'districts.json': 'data/generated/districts.json',
  'wards.json': 'data/generated/wards.json',
};
const otherFiles = {
  'dataset.json': 'data/metadata/dataset.json',
  'contract.json': 'fixtures/contract.json',
  'search-fold.json': 'fixtures/search-fold.json',
};

final String root = File.fromUri(Platform.script).parent.parent.path;

Never fail(String message) {
  stderr.writeln('data: $message');
  exit(1);
}

String sha256Of(File file) => sha256.convert(file.readAsBytesSync()).toString();

Map<String, Object?> readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;

void sync() {
  final source = Platform.environment['TANZANIA_GEO_DATA_DIR'] ??
      '${Directory(root).parent.path}/tanzania-geo-data';
  if (!File('$source/data/metadata/dataset.json').existsSync()) {
    fail('no dataset found at $source; set TANZANIA_GEO_DATA_DIR');
  }
  Directory('$root/data').createSync(recursive: true);
  final files = <String, String>{};
  for (final entry in {...datasetFiles, ...otherFiles}.entries) {
    final target = File('$root/data/${entry.key}');
    File('$source/${entry.value}').copySync(target.path);
    files[entry.key] = sha256Of(target);
  }
  final dataset = readJson('$root/data/dataset.json');
  final contract = readJson('$root/data/contract.json');
  // The same file, byte for byte, as every other TanzaniaGeo SDK writes.
  final lock = {
    'datasetVersion': dataset['dataset_version'],
    'schemaVersion': dataset['schema_version'],
    'contractVersion': contract['contract_version'],
    'files': files,
  };
  File('$root/data/lock.json').writeAsStringSync(
      '${const JsonEncoder.withIndent('  ').convert(lock)}\n');
}

void main(List<String> arguments) {
  if (!arguments.contains('--verify')) sync();

  final dataset = readJson('$root/data/dataset.json');
  final contract = readJson('$root/data/contract.json');
  final lock = readJson('$root/data/lock.json');
  final declared = dataset['files'] as Map<String, Object?>;
  final locked = lock['files'] as Map<String, Object?>;

  for (final entry in datasetFiles.entries) {
    final expected =
        (declared[entry.value] as Map<String, Object?>?)?['sha256'];
    if (expected == null) {
      fail('dataset.json has no checksum for ${entry.value}');
    }
    if (sha256Of(File('$root/data/${entry.key}')) != expected) {
      fail('${entry.key} does not match the checksum in dataset.json');
    }
  }
  for (final name in [...datasetFiles.keys, ...otherFiles.keys]) {
    if (sha256Of(File('$root/data/$name')) != locked[name]) {
      fail(
          '$name does not match data/lock.json; run `dart run tool/sync_data.dart`');
    }
  }
  if (contract['dataset_version'] != dataset['dataset_version']) {
    fail('the contract fixtures were generated for another dataset version');
  }
  if (lock['datasetVersion'] != dataset['dataset_version'] ||
      lock['contractVersion'] != contract['contract_version']) {
    fail(
        'data/lock.json names other versions; run `dart run tool/sync_data.dart`');
  }
  stdout.writeln(
    'data: dataset ${dataset['dataset_version']}, contract ${contract['contract_version']} '
    '(${contract['case_count']} cases), checksums verified',
  );
}
