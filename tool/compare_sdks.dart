// Compare this package with the JavaScript, Python and PHP SDKs, call by call.
//
//     dart run tool/compare_sdks.dart
//
// The shared fixtures hold 433 hand-picked cases. This goes wider: it builds
// about sixty thousand calls from the dataset itself (every record's name,
// parent, children and path; searches with typing mistakes, limits and
// `within`), runs each through every SDK found beside this folder, and
// requires identical answers.
//
// It needs the other SDKs checked out as ../tanzania-geo-js (built, so that
// dist/ exists), ../tanzania-geo-python and ../tanzania-geo-php (with
// vendor/). One that is missing, or whose runtime is not installed, is
// skipped and named. This is a development aid, not part of the test suite.

import 'dart:convert';
import 'dart:io';

import 'package:tanzania_geo/tanzania_geo.dart';

import '../test/support/contract_runner.dart';

final String root = File.fromUri(Platform.script).parent.parent.path;
final String siblings = Directory(root).parent.path;

typedef Call = ({String op, Map<String, Object?> args});

const python = r'''
import json, sys
import tanzania_geo as geo

out = []
for call in json.load(open(sys.argv[1], encoding="utf-8")):
    try:
        result = getattr(geo, call["op"])(**call["args"])
    except geo.AmbiguousNameError as error:
        out.append({"error": "ambiguous_name", "ids": [m.id for m in error.matches]})
        continue
    except (TypeError, ValueError):
        out.append({"error": "invalid_argument"})
        continue
    if result is None:
        out.append({"none": True})
    elif isinstance(result, str):
        out.append({"value": result})
    elif isinstance(result, list):
        out.append({"ids": [record.id for record in result]})
    else:
        out.append({"id": result.id})
json.dump(out, sys.stdout)
''';

const javascript = r'''
import fs from "node:fs";
const geo = await import(process.argv[3]);
const camel = (name) => name.replace(/_([a-z])/g, (_, c) => c.toUpperCase());
const out = [];
for (const call of JSON.parse(fs.readFileSync(process.argv[2], "utf8"))) {
  const { within, limit, fuzzy, ...rest } = call.args;
  const positional = Object.values(rest);
  const options = {};
  if (within !== undefined) options.within = within;
  if (limit !== undefined) options.limit = limit;
  if (fuzzy !== undefined) options.fuzzy = fuzzy;
  let result;
  try {
    result = geo[camel(call.op)](...positional, options);
  } catch (error) {
    if (error instanceof geo.AmbiguousNameError) {
      out.push({ error: "ambiguous_name", ids: error.matches.map((m) => m.id) });
    } else if (error instanceof RangeError || error instanceof TypeError) {
      out.push({ error: "invalid_argument" });
    } else {
      throw error;
    }
    continue;
  }
  if (result === null) out.push({ none: true });
  else if (typeof result === "string") out.push({ value: result });
  else if (Array.isArray(result)) out.push({ ids: result.map((r) => r.id) });
  else out.push({ id: result.id });
}
process.stdout.write(JSON.stringify(out));
''';

const php = r'''<?php
declare(strict_types=1);
require $argv[2];
use TanzaniaDevKit\TanzaniaGeo\Exception\AmbiguousNameException;
use TanzaniaDevKit\TanzaniaGeo\TanzaniaGeo;

$out = [];
foreach (json_decode(file_get_contents($argv[1]), true, flags: JSON_THROW_ON_ERROR) as $call) {
    $method = lcfirst(str_replace('_', '', ucwords($call['op'], '_')));
    $named = array_intersect_key($call['args'], ['within' => 1, 'limit' => 1, 'fuzzy' => 1]);
    $positional = array_values(array_diff_key($call['args'], $named));
    try {
        $result = TanzaniaGeo::$method(...$positional, ...$named);
    } catch (AmbiguousNameException $e) {
        $out[] = ['error' => 'ambiguous_name', 'ids' => array_map(fn ($m) => $m->id, $e->matches)];
        continue;
    } catch (InvalidArgumentException | TypeError) {
        $out[] = ['error' => 'invalid_argument'];
        continue;
    }
    $out[] = match (true) {
        $result === null => ['none' => true],
        is_string($result) => ['value' => $result],
        is_array($result) => ['ids' => array_map(fn ($r) => $r->id, $result)],
        default => ['id' => $result->id],
    };
}
echo json_encode($out, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE);
''';

/// The calls, built from the dataset so that they stay relevant as it changes.
List<Call> buildCalls() {
  final calls = <Call>[];
  void add(String op, [Map<String, Object?> args = const {}]) =>
      calls.add((op: op, args: args));

  final everything = TanzaniaGeo.getAllLocations();
  for (final op in [
    'get_regions',
    'get_districts',
    'get_wards',
    'get_all_locations',
  ]) {
    add(op);
  }

  for (final record in everything) {
    final id = record.id;
    add('get_location_by_id', {'id': id});
    add('get_parent', {'id': id});
    add('get_children', {'id': id});
    add('get_location_hierarchy', {'id': id});
    add('search_key', {'value': record.name});
    switch (record) {
      case Region():
        add('get_region_by_id', {'id': id});
        add('get_region_by_name', {'name': record.name.toUpperCase()});
        add('get_districts_by_region', {'region_id': id});
        add('get_wards_by_region', {'region_id': id});
        add('get_district_by_id', {'id': id});
      case District():
        add('get_district_by_id', {'id': id});
        add('get_district_by_name', {'name': record.name});
        add('get_district_by_name',
            {'name': record.name, 'within': record.regionId});
        add('get_wards_by_district', {'district_id': id});
        add('get_ward_by_id', {'id': id});
      case Ward():
        add('get_ward_by_id', {'id': id});
        add('get_ward_by_name', {'name': record.name});
        add('get_ward_by_name',
            {'name': record.name, 'within': record.districtId});
        add('get_ward_by_name',
            {'name': record.name.toLowerCase(), 'within': record.regionId});
        add('get_region_by_id', {'id': id});
    }
  }

  // Searches: for every 9th record, what a person might type for its name.
  for (var i = 0; i < everything.length; i += 9) {
    final record = everything[i];
    final name = record.name;
    final middle = name.length ~/ 2;
    final region = TanzaniaGeo.getLocationHierarchy(record.id)!.first.id;
    final queries = {
      name,
      name.substring(0, name.length < 3 ? name.length : 3),
      name.substring(name.length < 4 ? 0 : name.length - 4),
      name.substring(0, middle) + name.substring(middle + 1),
      '${name.substring(0, middle)}x${name.substring(middle)}',
      '${name.substring(0, middle)}q${name.substring(middle + 1)}',
    };
    for (final query in queries) {
      add('search_locations', {'query': query});
      add('search_locations', {'query': query, 'fuzzy': true});
      add('search_locations', {'query': query, 'fuzzy': true, 'limit': 5});
      add('search_wards', {'query': query, 'fuzzy': true, 'within': region});
      add('search_districts', {'query': query, 'fuzzy': true});
      add('search_regions', {'query': query, 'fuzzy': true, 'limit': 2});
    }
  }

  for (final value in [
    '', '   ', "'", 'NG’APA', 'Dar-es-Salaam', 'São Tomé', 'Straße', 'Łódź',
    '日本', 'a\u212Ab', 'Dule "B"', 'İstanbul', 'ﬁne', 'a😀b', 'e\u0301', //
  ]) {
    add('search_key', {'value': value});
    add('search_locations', {'query': value, 'fuzzy': true});
    add('get_ward_by_name', {'name': value});
  }
  for (final limit in [0, -1]) {
    add('search_locations', {'query': 'ma', 'limit': limit});
    add('search_wards', {'query': '', 'limit': limit});
  }
  for (final id in ['', 'nothing', 'tz-reg-arusha', ' TZ-REG-ARUSHA']) {
    add('get_location_by_id', {'id': id});
    add('get_children', {'id': id});
    add('get_location_hierarchy', {'id': id});
    add('search_locations', {'query': 'a', 'within': id});
  }
  return calls;
}

Map<String, Object?> observeHere(Call call) {
  final Object? result;
  try {
    result = callOperation(call.op, call.args);
  } on AmbiguousNameException catch (e) {
    return {
      'error': 'ambiguous_name',
      'ids': [for (final match in e.matches) match.id],
    };
  } on ArgumentError {
    return {'error': 'invalid_argument'};
  }
  return switch (result) {
    null => {'none': true},
    final String value => {'value': value},
    final List<Location> records => {
        'ids': [for (final record in records) record.id],
      },
    final Location record => {'id': record.id},
    _ => throw StateError('unexpected result of ${call.op}'),
  };
}

/// Runs a driver and returns its answers, or a reason it could not run.
(List<Object?>?, String?) runDriver(
  String executable,
  List<String> arguments, {
  Map<String, String> environment = const {},
}) {
  final ProcessResult result;
  try {
    result = Process.runSync(executable, arguments,
        environment: environment, stdoutEncoding: utf8, stderrEncoding: utf8);
  } on ProcessException {
    return (null, '$executable is not installed');
  }
  if (result.exitCode != 0) {
    return (null, 'it failed: ${'${result.stderr}'.trim().split('\n').last}');
  }
  return (jsonDecode('${result.stdout}') as List<Object?>, null);
}

void main() {
  final calls = buildCalls();
  final here = calls.map(observeHere).toList();
  stdout.writeln('compare: ${calls.length} calls, answered by tanzania_geo '
      '${TanzaniaGeo.version} for Dart');

  final work = Directory.systemTemp.createTempSync('tanzania-geo-compare-');
  var different = 0;
  var compared = 0;
  try {
    final callsFile = '${work.path}/calls.json';
    File(callsFile).writeAsStringSync(jsonEncode([
      for (final call in calls) {'op': call.op, 'args': call.args},
    ]));
    File('${work.path}/driver.py').writeAsStringSync(python);
    File('${work.path}/driver.mjs').writeAsStringSync(javascript);
    File('${work.path}/driver.php').writeAsStringSync(php);

    final js = '$siblings/tanzania-geo-js/dist/index.js';
    final py = '$siblings/tanzania-geo-python/src';
    final phpAutoload = '$siblings/tanzania-geo-php/vendor/autoload.php';
    final sdks = <String, (List<Object?>?, String?) Function()>{
      'JavaScript': () => File(js).existsSync()
          ? runDriver('node',
              ['${work.path}/driver.mjs', callsFile, Uri.file(js).toString()])
          : (null, '$js not found (run `npm run build` there)'),
      'Python': () => Directory(py).existsSync()
          ? runDriver('python3', ['${work.path}/driver.py', callsFile],
              environment: {'PYTHONPATH': py})
          : (null, '$py not found'),
      'PHP': () => File(phpAutoload).existsSync()
          ? runDriver(
              'php', ['${work.path}/driver.php', callsFile, phpAutoload])
          : (null, '$phpAutoload not found (run `composer install` there)'),
    };

    for (final MapEntry(key: name, value: run) in sdks.entries) {
      final (answers, problem) = run();
      if (answers == null) {
        stdout.writeln('  --  $name skipped: $problem');
        continue;
      }
      compared++;
      final differing = [
        for (var i = 0; i < calls.length; i++)
          if (answers.length != calls.length ||
              !jsonEquals(answers[i], here[i]))
            i,
      ];
      if (differing.isEmpty) {
        stdout.writeln('  ok  $name gives the same ${calls.length} answers');
      } else {
        different += differing.length;
        stdout.writeln('  DIFFERENT  $name: ${differing.length} calls');
        for (final i in differing.take(5)) {
          stdout.writeln('      ${calls[i].op} ${jsonEncode(calls[i].args)}\n'
              '        Dart:  ${jsonEncode(here[i])}\n'
              '        $name: ${i < answers.length ? jsonEncode(answers[i]) : 'no answer'}');
        }
      }
    }
  } finally {
    work.deleteSync(recursive: true);
  }
  if (different > 0) exit(1);
  if (compared == 0) {
    stderr.writeln('compare: no other SDK could be run');
    exit(2);
  }
  stdout.writeln('compare: identical in $compared other SDK(s)');
}
