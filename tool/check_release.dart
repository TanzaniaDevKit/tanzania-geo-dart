// Refuse a release that is not ready.
//
//     dart run tool/check_release.dart v0.1.0
//
// Run it before tagging. The publish workflow runs it again, and
// `dart pub publish` itself refuses while pubspec.yaml says `publish_to: none`.

import 'dart:io';

final String root = File.fromUri(Platform.script).parent.parent.path;

String read(String name) => File('$root/$name').readAsStringSync();

void main(List<String> arguments) {
  if (arguments.length != 1) {
    stderr.writeln('usage: dart run tool/check_release.dart v<version>');
    exit(2);
  }
  final tag = arguments.single;
  final pubspec = read('pubspec.yaml');
  final version =
      RegExp(r'^version: (\S+)$', multiLine: true).firstMatch(pubspec)?[1];
  final declared = RegExp(r"static const String version = '([^']+)'")
      .firstMatch(read('lib/src/tanzania_geo.dart'))?[1];
  final heading =
      RegExp('^## ${RegExp.escape(version ?? '')}(.*)\$', multiLine: true)
          .firstMatch(read('CHANGELOG.md'));
  final license = File('$root/LICENSE').existsSync() ? read('LICENSE') : null;

  final problems = [
    if (tag != 'v$version')
      'the tag $tag does not match the version in pubspec.yaml ($version)',
    if (declared != version)
      'TanzaniaGeo.version ($declared) does not match pubspec.yaml ($version)',
    if (heading == null)
      'CHANGELOG.md has no section for $version'
    else if (!RegExp(r'^ - \d{4}-\d{2}-\d{2}$').hasMatch(heading[1]!))
      'the CHANGELOG.md section for $version has no release date '
          '(it says "${heading[1]!.replaceFirst(' - ', '')}")',
    if (license == null)
      'there is no LICENSE file'
    else if (license.contains('NO LICENSE HAS BEEN GRANTED'))
      'LICENSE is still the placeholder: the data license must be resolved '
          'first (see LICENSING.md in the data repository)',
    if (RegExp(r'^publish_to:\s*none', multiLine: true).hasMatch(pubspec))
      'pubspec.yaml still says "publish_to: none"',
    if (!RegExp(r'^repository:\s*\S', multiLine: true).hasMatch(pubspec))
      'pubspec.yaml has no "repository" field: the source repository does '
          'not exist yet',
    if (read('README.md').contains('not published to pub.dev'))
      'README.md still carries the "not published" status notice',
  ];

  if (problems.isNotEmpty) {
    stderr.writeln('release: BLOCKED');
    for (final problem in problems) {
      stderr.writeln('  - $problem');
    }
    exit(1);
  }
  stdout.writeln('release: $tag is ready');
}
