// Check the package the way a user would meet it.
//
//     dart run tool/check_package.dart
//
// 1. pubspec.yaml declares no runtime dependency.
// 2. `dart pub publish --dry-run` accepts the package and would upload exactly
//    the expected files. The dry run is made on a scratch copy without the
//    `publish_to: none` line, which pub would otherwise stop at. Nothing is
//    uploaded, and the real pubspec.yaml is not touched.
// 3. A new project that depends on those files alone resolves offline, with
//    nothing else pulled in, and a program using the package gives the same
//    answers run from source, compiled to a native executable, and compiled
//    to JavaScript (if Node.js is installed).

import 'dart:convert';
import 'dart:io';

final String root = File.fromUri(Platform.script).parent.parent.path;

/// The whole published package. Anything else in the archive is a mistake.
const expectedFiles = [
  'CHANGELOG.md',
  'DATA-NOTICE.md',
  'LICENSE',
  'README.md',
  'analysis_options.yaml',
  'example/main.dart',
  'lib/src/exceptions.dart',
  'lib/src/generated/data.g.dart',
  'lib/src/models.dart',
  'lib/src/normalize.dart',
  'lib/src/search.dart',
  'lib/src/store.dart',
  'lib/src/tanzania_geo.dart',
  'lib/tanzania_geo.dart',
  'pubspec.yaml',
];

const smoke = r'''
import 'package:tanzania_geo/tanzania_geo.dart';

void check(bool condition, String what) {
  if (!condition) throw StateError('smoke test failed: $what');
}

void main() {
  check(TanzaniaGeo.getRegions().length == 31, 'regions');
  check(TanzaniaGeo.getWards().length == 4080, 'wards');
  check(
    TanzaniaGeo.searchLocations('dar es salam', fuzzy: true).first.name ==
        'Dar es Salaam',
    'fuzzy search',
  );
  final path = TanzaniaGeo.getLocationHierarchy('TZ-WRD-ARUSHA-ARUMERU-AKHERI');
  check(path!.map((l) => l.name).join('/') == 'Arusha/Arumeru/Akheri', 'path');
  try {
    TanzaniaGeo.getWardByName('Majengo');
    check(false, 'expected AmbiguousNameException');
  } on AmbiguousNameException catch (e) {
    check(e.matches.length == 20, 'ambiguous matches');
  }
  final info = TanzaniaGeo.getDatasetInfo();
  print('${TanzaniaGeo.version} ${info.datasetVersion} ${info.contractVersion}');
}
''';

Never fail(String message) {
  stderr.writeln('package: $message');
  exit(1);
}

void ok(String message) => stdout.writeln('  ok  $message');

String run(String executable, List<String> arguments, String directory) {
  final result = Process.runSync(executable, arguments,
      workingDirectory: directory, runInShell: Platform.isWindows);
  final output = '${result.stdout}${result.stderr}';
  if (result.exitCode != 0) {
    fail('$executable ${arguments.join(' ')} failed:\n$output');
  }
  return output;
}

String dart(List<String> arguments, String directory) =>
    run(Platform.resolvedExecutable, arguments, directory);

/// Reads the file list out of the tree `dart pub publish --dry-run` prints.
List<String> filesInTree(String output) {
  final files = <String>[];
  final folders = <String>[];
  final entry = RegExp(r'^((?:│   |    )*)[├└]── (.+?)( \(.+\))?$');
  for (final line in const LineSplitter().convert(output)) {
    final match = entry.firstMatch(line);
    if (match == null) continue;
    final depth = match[1]!.length ~/ 4;
    folders.length = depth;
    if (match[3] == null) {
      folders.add(match[2]!);
    } else {
      files.add([...folders, match[2]!].join('/'));
    }
  }
  return files..sort();
}

void copyTree(Directory from, Directory to, {required Set<String> skip}) {
  for (final entity in from.listSync()) {
    final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    if (skip.contains(name)) continue;
    if (entity is Directory) {
      copyTree(entity, Directory('${to.path}/$name')..createSync(), skip: skip);
    } else if (entity is File) {
      entity.copySync('${to.path}/$name');
    }
  }
}

void main() {
  final pubspec = File('$root/pubspec.yaml').readAsStringSync();
  final version =
      RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)![1]!;
  stdout.writeln('package: checking tanzania_geo $version');

  if (RegExp(r'^dependencies:', multiLine: true).hasMatch(pubspec)) {
    fail('pubspec.yaml declares runtime dependencies; there must be none');
  }
  ok('pubspec.yaml declares no runtime dependency');

  final work = Directory.systemTemp.createTempSync('tanzania-geo-dart-');
  try {
    // --- what would be published ---------------------------------------------
    final copy = Directory('${work.path}/copy')..createSync();
    // `.git` is left out so that pub judges the files, not the state of the
    // working tree: a copy of the index would be reported as uncommitted work.
    copyTree(Directory(root), copy, skip: {
      '.dart_tool',
      '.git',
      'pubspec.lock',
      'flutter_app',
      'build',
      'doc',
    });
    final copied = File('${copy.path}/pubspec.yaml');
    copied.writeAsStringSync(pubspec.replaceFirst(
        RegExp(r'^publish_to: none\n', multiLine: true), ''));
    dart(['pub', 'get', '--offline'], copy.path);
    // Pub exits non-zero when it has anything to say, so the exit code is not
    // used: the file list and every remark are checked below instead.
    final dryRunResult = Process.runSync(
        Platform.resolvedExecutable, ['pub', 'publish', '--dry-run'],
        workingDirectory: copy.path);
    final dryRun = '${dryRunResult.stdout}${dryRunResult.stderr}';
    if (!dryRun.contains('Total compressed archive size')) {
      fail('dart pub publish --dry-run did not get as far as an archive:\n'
          '$dryRun');
    }
    final files = filesInTree(dryRun);
    if (files.join('\n') != expectedFiles.join('\n')) {
      final extra = files.toSet().difference(expectedFiles.toSet());
      final missing = expectedFiles.toSet().difference(files.toSet());
      fail('the archive is not the expected ${expectedFiles.length} files.\n'
          '  unexpected: ${extra.join(', ')}\n  missing: ${missing.join(', ')}');
    }
    final size = RegExp(r'Total compressed archive size: (.+?)\.\s')
        .firstMatch(dryRun)?[1];
    // Pub asks for a "homepage" or "repository" field. pubspec.yaml names the
    // repository, so no remark is expected; tool/check_release.dart refuses a
    // release if the field is ever removed. Any other remark fails this check.
    final hasRepository =
        RegExp(r'^repository:', multiLine: true).hasMatch(pubspec);
    final remarks = [
      for (final line in const LineSplitter().convert(dryRun))
        if (line.startsWith('* ')) line.substring(2)
    ];
    final unexpected = [
      for (final remark in remarks)
        if (hasRepository || !remark.contains('"homepage" or "repository"'))
          remark
    ];
    if (unexpected.isNotEmpty) {
      fail('dart pub publish --dry-run objects:\n  ${unexpected.join('\n  ')}');
    }
    ok('pub publish --dry-run: exactly ${files.length} files, $size compressed');
    for (final remark in remarks) {
      stdout.writeln('      expected for now, pub says: $remark');
    }

    var bytes = 0;
    final package = Directory('${work.path}/package')..createSync();
    for (final file in expectedFiles) {
      final target = File('${package.path}/$file');
      target.parent.createSync(recursive: true);
      File('${copy.path}/$file').copySync(target.path);
      bytes += target.lengthSync();
    }
    ok('unpacked, those files are ${(bytes / 1024).toStringAsFixed(1)} kB');

    // --- a project that uses it ----------------------------------------------
    final consumer = Directory('${work.path}/consumer/bin')
      ..createSync(recursive: true);
    final project = consumer.parent.path;
    File('$project/pubspec.yaml').writeAsStringSync('''
name: consumer
publish_to: none
environment:
  sdk: ^3.0.0
dependencies:
  tanzania_geo:
    path: ../package
''');
    File('$project/bin/smoke.dart').writeAsStringSync(smoke);
    dart(['pub', 'get', '--offline'], project);
    final config = jsonDecode(
            File('$project/.dart_tool/package_config.json').readAsStringSync())
        as Map<String, Object?>;
    final resolved = [
      for (final entry in config['packages'] as List<Object?>)
        (entry as Map<String, Object?>)['name'] as String,
    ]..sort();
    if (resolved.join(',') != 'consumer,tanzania_geo') {
      fail('depending on the package pulled in: ${resolved.join(', ')}');
    }
    ok('a new project resolves offline with tanzania_geo and nothing else');

    final expected = '$version 0.1.0 1.0.0';
    void sameAnswer(String output, String how) {
      if (output.trim() != expected) {
        fail('$how printed "${output.trim()}", expected "$expected"');
      }
      ok('the installed package works $how');
    }

    sameAnswer(dart(['run', 'bin/smoke.dart'], project), 'run from source');

    final exe = '$project/smoke${Platform.isWindows ? '.exe' : ''}';
    dart(['compile', 'exe', 'bin/smoke.dart', '-o', exe], project);
    sameAnswer(run(exe, const [], project), 'compiled to a native executable');

    dart(['compile', 'js', '-O2', 'bin/smoke.dart', '-o', 'smoke.js'], project);
    final js = File('$project/smoke.js').lengthSync();
    final node =
        Process.runSync('node', ['--version'], runInShell: Platform.isWindows);
    if (node.exitCode == 0) {
      sameAnswer(
          run('node', ['smoke.js'], project),
          'compiled to JavaScript (${(js / 1024).toStringAsFixed(0)} kB) on '
          'Node.js ${'${node.stdout}'.trim()}');
    } else {
      stdout
          .writeln('  --  compiles to JavaScript; Node.js not found, not run');
    }
  } finally {
    work.deleteSync(recursive: true);
  }
  stdout.writeln('Package checks passed.');
}
