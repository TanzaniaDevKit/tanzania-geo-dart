// Checks that need the file system: the vendored dataset, its checksums, and
// that the generated sources are current. VM only.
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:tanzania_geo/src/generated/data.g.dart' as data;
import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

import 'support/contract.g.dart';

Object? readData(String name) =>
    jsonDecode(File('data/$name').readAsStringSync());

String sha256OfFile(String name) =>
    sha256.convert(File('data/$name').readAsBytesSync()).toString();

ProcessResult dart(List<String> arguments) =>
    Process.runSync(Platform.resolvedExecutable, arguments);

void main() {
  final lock = readData('lock.json') as Map<String, Object?>;
  final dataset = readData('dataset.json') as Map<String, Object?>;

  group('checksums', () {
    test('every vendored file matches data/lock.json', () {
      final locked = lock['files'] as Map<String, Object?>;
      expect(locked.keys, [
        'regions.json',
        'districts.json',
        'wards.json',
        'dataset.json',
        'contract.json',
        'search-fold.json',
      ]);
      for (final MapEntry(key: name, value: expected) in locked.entries) {
        expect(sha256OfFile(name), expected, reason: name);
      }
    });

    test('the three data files match the dataset\'s own metadata', () {
      final declared = dataset['files'] as Map<String, Object?>;
      for (final name in ['regions.json', 'districts.json', 'wards.json']) {
        final entry = declared['data/generated/$name'] as Map<String, Object?>;
        expect(sha256OfFile(name), entry['sha256'], reason: name);
        expect(File('data/$name').lengthSync(), entry['bytes'], reason: name);
        expect(data.canonicalSha256[name], entry['sha256'], reason: name);
      }
    });

    test('the lock file is the one the other SDKs carry', () {
      expect(lock['datasetVersion'], '0.1.0');
      expect(lock['schemaVersion'], '1.0.0');
      expect(lock['contractVersion'], '1.0.0');
      // SHA-256 of data/lock.json in tanzania-geo-js, -python and -php.
      expect(
        sha256OfFile('lock.json'),
        '4af9d04aaa502df77564d3016fa526eb5b2e72e3300707e0582a398da73b1b10',
      );
    });

    test('tool/sync_data.dart --verify agrees', () {
      final result = dart(['run', 'tool/sync_data.dart', '--verify']);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(
        result.stdout,
        contains('dataset 0.1.0, contract 1.0.0 (433 cases), '
            'checksums verified'),
      );
    });
  });

  test('the generated sources are current', () {
    final result = dart(['run', 'tool/generate_data.dart', '--check']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  group('decoded records equal the canonical records, field by field', () {
    final levels = <String, List<Location> Function()>{
      'regions.json': TanzaniaGeo.getRegions,
      'districts.json': TanzaniaGeo.getDistricts,
      'wards.json': TanzaniaGeo.getWards,
    };
    for (final MapEntry(key: file, value: load) in levels.entries) {
      test(file, () {
        final decoded = load()..sort((a, b) => a.id.compareTo(b.id));
        final canonical = readData(file) as List<Object?>;
        expect([for (final record in decoded) record.toJson()], canonical);
        // Field order too, so that jsonEncode output matches the files.
        expect(
          [for (final record in decoded) record.toJson().keys.toList()],
          [for (final record in canonical) (record as Map).keys.toList()],
        );
      });
    }
  });

  test('dataset.json agrees with getDatasetInfo', () {
    final info = TanzaniaGeo.getDatasetInfo();
    expect(info.datasetVersion, dataset['dataset_version']);
    expect(info.schemaVersion, dataset['schema_version']);
    expect(info.countryCode, dataset['country_code']);
    final counts = dataset['record_counts'] as Map<String, Object?>;
    expect(info.recordCounts.toJson(), {...counts}..remove('total'));
    expect(TanzaniaGeo.getAllLocations(), hasLength(counts['total'] as int));
  });

  test('the embedded contract cases are the vendored ones', () {
    final contract = readData('contract.json') as Map<String, Object?>;
    expect(
        [for (final line in fixtureCases) jsonDecode(line)], contract['cases']);
    expect(fixtureContractVersion, contract['contract_version']);
    expect(fixtureDatasetVersion, contract['dataset_version']);
    expect(fixtureCaseCount, contract['case_count']);
  });

  test('the embedded fold table is the vendored one, lower-cased', () {
    final fold = (readData('search-fold.json') as Map<String, Object?>)['map']
        as Map<String, Object?>;
    expect(fold, hasLength(176));
    expect(data.fold, {
      for (final MapEntry(key: letter, value: replacement) in fold.entries)
        letter.codeUnitAt(0): (replacement as String).toLowerCase(),
    });
    for (final MapEntry(key: letter, value: replacement) in fold.entries) {
      expect(
          TanzaniaGeo.searchKey(letter), (replacement as String).toLowerCase());
    }
  });

  group('the package', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();

    test('pubspec.yaml carries the version TanzaniaGeo.version reports', () {
      expect(
        RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)?[1],
        TanzaniaGeo.version,
      );
    });

    test('there are no runtime dependencies', () {
      expect(
          pubspec, isNot(contains(RegExp(r'^dependencies:', multiLine: true))));
    });

    test('the library uses no platform library', () {
      // dart:io, dart:html, dart:ffi and the like would tie it to a platform.
      for (final file in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'))) {
        final imports =
            RegExp(r'''^\s*(?:import|export)\s+['"]([^'"]+)''', multiLine: true)
                .allMatches(file.readAsStringSync())
                .map((match) => match[1]!);
        for (final uri in imports) {
          expect(uri, isNot(startsWith('dart:')), reason: file.path);
          expect(uri, isNot(startsWith('package:')), reason: file.path);
        }
      }
    });

    test('the changelog and readme name the embedded versions', () {
      final changelog = File('CHANGELOG.md').readAsStringSync();
      expect(changelog, contains('## ${TanzaniaGeo.version}'));
      expect(changelog, contains('Dataset ${data.datasetVersion}'));
      final readme = File('README.md').readAsStringSync();
      expect(
        readme,
        contains('| ${TanzaniaGeo.version} | ${data.datasetVersion} | '
            '${data.contractVersion} |'),
      );
    });
  });
}
