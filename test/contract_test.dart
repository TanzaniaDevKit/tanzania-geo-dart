// The shared cross-SDK fixtures. Every TanzaniaGeo SDK must pass the same 433
// cases. Runs on every platform: the cases are embedded in
// support/contract.g.dart.

import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

import 'support/contract.g.dart';
import 'support/contract_runner.dart';

void main() {
  final cases = contractCases();

  test('the fixtures are for this package', () {
    final info = TanzaniaGeo.getDatasetInfo();
    expect(fixtureContractVersion, info.contractVersion);
    expect(fixtureDatasetVersion, info.datasetVersion);
    expect(cases, hasLength(fixtureCaseCount));
    expect(cases, hasLength(433));
  });

  test('every contract operation is implemented, and nothing else is assumed',
      () {
    expect({for (final c in cases) c.op}, operations.keys.toSet());
    expect(operations, hasLength(23));
  });

  test('case names are unique', () {
    expect({for (final c in cases) describe(c)}, hasLength(cases.length));
  });

  test('the runner used on devices agrees: no failures', () {
    expect(runContract(), isEmpty);
  });

  group('contract', () {
    for (final c in cases) {
      test(describe(c), () => expect(observe(c), c.expect));
    }
  });
}
