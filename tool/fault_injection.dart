// Prove that the tests notice when the library is wrong.
//
//     dart run tool/fault_injection.dart            every fault
//     dart run tool/fault_injection.dart 3 7        only faults 3 and 7
//
// Each fault is one small, deliberate mistake in lib/: a wrong comparison, a
// dropped option, a changed letter in the data. The package is copied to a
// temporary folder, one fault at a time is applied to the copy, and the VM
// tests are run there. A fault that no test fails on is a hole in the tests,
// and this script then exits with an error.
//
// The working tree is only read, never changed.

import 'dart:convert';
import 'dart:io';

final String root = File.fromUri(Platform.script).parent.parent.path;

const api = 'lib/src/tanzania_geo.dart';
const dataFile = 'lib/src/generated/data.g.dart';
const exceptions = 'lib/src/exceptions.dart';
const models = 'lib/src/models.dart';
const normalize = 'lib/src/normalize.dart';
const search = 'lib/src/search.dart';
const store = 'lib/src/store.dart';

typedef Fault = ({String what, String file, String from, String to});

const List<Fault> faults = [
  // --- search key ------------------------------------------------------------
  (
    what: 'search key: apostrophes separate words instead of joining them',
    file: normalize,
    from: '(unit >= 0x0300 && unit <= 0x036F) || _isQuote(unit)',
    to: '(unit >= 0x0300 && unit <= 0x036F)',
  ),
  (
    what: 'search key: the last combining mark (U+036F) is not deleted',
    file: normalize,
    from: 'unit <= 0x036F) ||',
    to: 'unit <= 0x036E) ||',
  ),
  (
    what: 'search key: accented letters are not folded',
    file: normalize,
    from: 'unit <= 0x17F && fold.containsKey(unit)',
    to: 'unit <= 0x17F && fold.containsKey(-unit)',
  ),
  (
    what: 'search key: Z is not lower-cased',
    file: normalize,
    from: 'unit >= 0x41 && unit <= 0x5A) {',
    to: 'unit >= 0x41 && unit <= 0x59) {',
  ),
  (
    what: 'search key: a run of separators becomes several spaces',
    file: normalize,
    from: 'if (key.isNotEmpty) key.writeCharCode(0x20);\n'
        '      separatorPending = false;',
    to: 'if (key.isNotEmpty) key.writeCharCode(0x20);',
  ),
  (
    what: 'search key: the backtick is not treated as an apostrophe',
    file: normalize,
    from: '    unit == 0x60 ||\n',
    to: '',
  ),
  // --- data and order ----------------------------------------------------------
  (
    what: 'data: one letter of one ward name is changed',
    file: dataFile,
    from: 'AKHERI|Akheri;',
    to: 'AKHERI|Akherl;',
  ),
  (
    what: 'data: one ward is dropped',
    file: dataFile,
    from: 'AKHERI|Akheri;',
    to: '',
  ),
  (
    what: 'data: one fold replacement is wrong',
    file: dataFile,
    from: "0xDF: 'ss',",
    to: "0xDF: 's',",
  ),
  (
    what: 'data: a checksum constant is altered along with nothing else',
    file: dataFile,
    from: "'843add5c",
    to: "'843add5d",
  ),
  (
    what: 'decoding: an identifier stored whole (=ID) gets the prefix anyway',
    file: store,
    from: "tail.startsWith('=') ? tail.substring(1) : '\$prefix\$tail'",
    to: "'\$prefix\$tail'",
  ),
  (
    what: 'decoding: a ward is given its district as its region',
    file: store,
    from: 'regionId: _storedDistricts[i].regionId,',
    to: 'regionId: _storedDistricts[i].id,',
  ),
  (
    what: 'name order: ties are broken by identifier, descending',
    file: store,
    from: 'stored[a].id.compareTo(stored[b].id)',
    to: 'stored[b].id.compareTo(stored[a].id)',
  ),
  (
    what: 'name order: sorted by raw name instead of search key',
    file: store,
    from: 'final byKey = keys[a].compareTo(keys[b]);',
    to: 'final byKey = stored[a].name.compareTo(stored[b].name);',
  ),
  // --- lookups -----------------------------------------------------------------
  (
    what: 'getChildren returns nothing for a district',
    file: api,
    from: 'if (store.districts.byId.containsKey(id)) {',
    to: 'if (store.districts.byId.containsKey("no \$id")) {',
  ),
  (
    what: 'getLocationHierarchy lists the record first, the region last',
    file: api,
    from: 'path.insert(0, record);',
    to: 'path.add(record);',
  ),
  (
    what: 'getParent of a ward returns its region',
    file: api,
    from: 'final parentId = store.locationById(id)?.parentId;',
    to: 'final found = store.locationById(id);\n'
        '    final parentId = found is Ward ? found.regionId : found?.parentId;',
  ),
  (
    what: 'getDistrictsByRegion hands out the internal list',
    file: api,
    from: 'List.of(store.districtsIn(regionId));',
    to: 'store.districtsIn(regionId);',
  ),
  (
    what: 'getLocationById does not find wards',
    file: store,
    from: 'regions.byId[id] ?? districts.byId[id] ?? wards.byId[id];',
    to: 'regions.byId[id] ?? districts.byId[id];',
  ),
  (
    what: 'by-name lookup returns the first of several matches',
    file: search,
    from:
        'if (matches.length > 1) throw AmbiguousNameException(name, matches);',
    to: '',
  ),
  (
    what: 'by-name lookup ignores within',
    file: search,
    from:
        'if (within == null || isWithin(record, within)) matches.add(record);',
    to: 'matches.add(record);',
  ),
  (
    what: 'within: a ward is not inside its region',
    file: search,
    from: 'record.districtId == ancestorId || record.regionId == ancestorId',
    to: 'record.districtId == ancestorId',
  ),
  // --- search ------------------------------------------------------------------
  (
    what: 'search: a later-word match is ranked as a plain substring',
    file: search,
    from: '} else if (key.contains(laterWord)) {\n        rank = 2;',
    to: '} else if (key.contains(laterWord)) {\n        rank = 3;',
  ),
  (
    what: 'search: an exact match is ranked as a prefix',
    file: search,
    from: 'if (key == q) {\n        rank = 0;',
    to: 'if (key == q) {\n        rank = 1;',
  ),
  (
    what: 'search: fuzzy tolerance starts at 5 characters, not 4',
    file: search,
    from: 'if (queryKey.length < 4) return 0;',
    to: 'if (queryKey.length < 5) return 0;',
  ),
  (
    what: 'search: two edits are allowed from 7 characters, not 8',
    file: search,
    from: 'return queryKey.length < 8 ? 1 : 2;',
    to: 'return queryKey.length < 7 ? 1 : 2;',
  ),
  (
    what: 'search: edit distance gives up one step too early',
    file: search,
    from: 'if (smallest > maximum) return maximum + 1;',
    to: 'if (smallest >= maximum) return maximum + 1;',
  ),
  (
    what: 'search: the edit-distance rows are not reset between candidates',
    file: search,
    from: '    previous[j] = j;\n',
    to: '',
  ),
  (
    what: 'search: substitutions cost 2',
    file: search,
    from: '(unit == b.codeUnitAt(j - 1) ? 0 : 1)',
    to: '(unit == b.codeUnitAt(j - 1) ? 0 : 2)',
  ),
  (
    what: 'search: names longer or shorter than the query are never fuzzy '
        'matches',
    file: search,
    from: '(key.length - q.length).abs() <= allowed',
    to: '(key.length - q.length).abs() < allowed',
  ),
  (
    what: 'search: results are not ordered by level',
    file: search,
    from: 'if (order == 0) order = a.level - b.level;\n',
    to: '',
  ),
  (
    what: 'search: results are not ordered by edit distance',
    file: search,
    from: 'if (order == 0) order = a.distance - b.distance;\n',
    to: '',
  ),
  (
    what: 'search: limit 0 is accepted',
    file: search,
    from: 'if (limit != null && limit < 1) {',
    to: 'if (limit != null && limit < 0) {',
  ),
  (
    what: 'search: limit returns one result too many',
    file: search,
    from: 'final count = limit == null || limit > hits.length ? hits.length : '
        'limit;',
    to: 'final count = limit == null || limit >= hits.length ? hits.length : '
        'limit + 1;',
  ),
  (
    what: 'search: an invalid limit is not reported for an empty query',
    file: search,
    from: '  _checkLimit(limit);\n  final q = searchKey(query);\n'
        '  if (q.isEmpty) return [];',
    to: '  final q = searchKey(query);\n  if (q.isEmpty) return [];\n'
        '  _checkLimit(limit);',
  ),
  (
    what: 'searchDistricts ignores fuzzy',
    file: api,
    from: 'search([store.districts], query, within, limit, fuzzy);',
    to: 'search([store.districts], query, within, limit, false);',
  ),
  // --- records and exceptions ----------------------------------------------------
  (
    what: 'Ward equality ignores the district',
    file: models,
    from: '      other.districtId == districtId &&\n',
    to: '',
  ),
  (
    what: 'toJson writes parentId instead of parent_id for districts',
    file: models,
    from: "'parent_id': parentId,\n        'region_id': regionId,",
    to: "'parentId': parentId,\n        'region_id': regionId,",
  ),
  (
    what: 'AmbiguousNameException.matches can be modified',
    file: exceptions,
    from: ': matches = List.unmodifiable(matches),',
    to: ': matches = List.of(matches),',
  ),
];

Never fail(String message) {
  stderr.writeln('faults: $message');
  exit(2);
}

void copyTree(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final entity in from.listSync()) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (name == 'flutter_app' || name.startsWith('.')) continue;
    if (entity is Directory) {
      copyTree(entity, Directory('${to.path}/$name'));
    } else if (entity is File) {
      entity.copySync('${to.path}/$name');
    }
  }
}

/// Runs the VM tests in [directory] and returns the names of those that fail.
List<String> failingTests(String directory) {
  final result = Process.runSync(
      Platform.resolvedExecutable, ['test', '--reporter', 'json'],
      workingDirectory: directory, stdoutEncoding: utf8);
  final names = <int, String>{};
  final failed = <String>[];
  for (final line in const LineSplitter().convert('${result.stdout}')) {
    if (!line.startsWith('{')) continue;
    final event = jsonDecode(line) as Map<String, Object?>;
    if (event
        case {'type': 'testStart', 'test': final Map<String, Object?> t}) {
      names[t['id'] as int] = t['name'] as String;
    } else if (event
        case {
          'type': 'testDone',
          'testID': final int id,
          'result': final String outcome,
          'hidden': false,
        } when outcome != 'success') {
      failed.add(names[id] ?? '?');
    }
  }
  if (result.exitCode != 0 && failed.isEmpty) {
    failed.add('the tests did not compile or could not be loaded');
  }
  return failed;
}

void main(List<String> arguments) {
  final chosen = arguments.isEmpty
      ? [for (var i = 1; i <= faults.length; i++) i]
      : arguments.map(int.parse).toList();

  // Every fault must apply to the code as it is today.
  for (final (index, fault) in faults.indexed) {
    final source = File('$root/${fault.file}').readAsStringSync();
    if (fault.from.allMatches(source).length != 1) {
      fail('fault ${index + 1} (${fault.what}) no longer matches '
          '${fault.file} exactly once; update tool/fault_injection.dart');
    }
  }

  final work = Directory.systemTemp.createTempSync('tanzania-geo-faults-');
  var survived = 0;
  try {
    copyTree(Directory(root), work);
    final get = Process.runSync(
        Platform.resolvedExecutable, ['pub', 'get', '--offline'],
        workingDirectory: work.path);
    if (get.exitCode != 0) fail('pub get failed:\n${get.stderr}');

    final baseline = failingTests(work.path);
    if (baseline.isNotEmpty) {
      fail('the tests fail before any fault is injected:\n'
          '  ${baseline.join('\n  ')}');
    }
    stdout.writeln('faults: the unmodified copy passes; '
        'injecting ${chosen.length} of ${faults.length}');

    for (final number in chosen) {
      final fault = faults[number - 1];
      final file = File('${work.path}/${fault.file}');
      final original = file.readAsStringSync();
      file.writeAsStringSync(original.replaceFirst(fault.from, fault.to));
      final failed = failingTests(work.path);
      file.writeAsStringSync(original);
      final label = number.toString().padLeft(2);
      if (failed.isEmpty) {
        survived++;
        stdout.writeln('$label. NOT CAUGHT  ${fault.what}');
      } else {
        stdout
            .writeln('$label. caught by ${failed.length.toString().padLeft(3)}'
                ' test${failed.length == 1 ? ' ' : 's'}  ${fault.what}');
      }
    }
  } finally {
    work.deleteSync(recursive: true);
  }
  if (survived > 0) {
    stderr.writeln('faults: $survived fault(s) were not caught');
    exit(1);
  }
  stdout.writeln('faults: all ${chosen.length} were caught');
}
