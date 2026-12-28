// The package's own conformance checks, run by `flutter test` on the Flutter
// tester. They are shared with the package's tests through relative imports,
// which Flutter's browser test runner cannot follow outside the application;
// in a browser the same checks run with `dart test -p chrome` in the package.
@TestOn('vm')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:tanzania_geo/tanzania_geo.dart';

import '../../../test/support/contract_runner.dart';
import '../../../test/support/integrity.dart';

void main() {
  test('all 433 shared contract cases pass', () {
    expect(contractCases(), hasLength(433));
    expect(runContract(), isEmpty);
  });

  test('the embedded data is the canonical dataset, byte for byte', () {
    expect(corruptedFiles(), isEmpty);
    expect(TanzaniaGeo.getAllLocations(), hasLength(4265));
  });
}
