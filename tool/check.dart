// Run every check CI runs, in order, stopping at the first failure.
//
//     dart run tool/check.dart          on the Dart VM
//     dart run tool/check.dart --web    also the tests in Chrome, compiled to
//                                       JavaScript and to WebAssembly

import 'dart:io';

final String root = File.fromUri(Platform.script).parent.parent.path;

Future<void> step(String title, List<String> arguments) async {
  stdout.writeln('\n--- $title');
  final process = await Process.start(Platform.resolvedExecutable, arguments,
      workingDirectory: root, mode: ProcessStartMode.inheritStdio);
  final code = await process.exitCode;
  if (code != 0) {
    stderr.writeln('\ncheck: FAILED at "$title"');
    exit(code);
  }
}

Future<void> main(List<String> arguments) async {
  await step('vendored dataset matches its checksums',
      ['run', 'tool/sync_data.dart', '--verify']);
  await step('generated sources are current',
      ['run', 'tool/generate_data.dart', '--check']);
  await step('formatting', [
    'format',
    '--output=none',
    '--set-exit-if-changed',
    'lib',
    'test',
    'tool',
    'example/main.dart'
  ]);
  await step('static analysis', ['analyze', '--fatal-infos']);
  await step('tests on the Dart VM', ['test']);
  if (arguments.contains('--web')) {
    await step(
        'tests in Chrome, compiled to JavaScript', ['test', '-p', 'chrome']);
    await step('tests in Chrome, compiled to WebAssembly',
        ['test', '-p', 'chrome', '-c', 'dart2wasm']);
  }
  await step('API documentation builds', ['doc', '--dry-run']);
  await step('package contents and a project that uses it',
      ['run', 'tool/check_package.dart']);
  stdout.writeln('\ncheck: all passed');
}
