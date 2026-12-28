// Runs inside the application, on a real target: a desktop window, a
// simulator, an emulator or a device.
//
//     flutter test integration_test -d macos
//     flutter test integration_test -d <simulator or emulator id>

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:tanzania_geo_example/main.dart';

import '../../../test/support/contract_runner.dart';
import '../../../test/support/integrity.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('all 433 shared contract cases pass on this target', (
    tester,
  ) async {
    expect(contractCases(), hasLength(433));
    expect(runContract(), isEmpty);
  });

  testWidgets('the embedded data is the canonical dataset, byte for byte', (
    tester,
  ) async {
    expect(corruptedFiles(), isEmpty);
    expect(TanzaniaGeo.getAllLocations(), hasLength(4265));
  });

  testWidgets('choosing an address and searching in the running app', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());

    Future<void> choose(String label, String name) async {
      await tester.tap(
        find.widgetWithText(DropdownButtonFormField<String>, label),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    await choose('Region', 'Arusha');
    await choose('District', 'Arumeru');
    await choose('Ward', 'Akheri');
    expect(
      tester.widget<Text>(find.byKey(const Key('address'))).data,
      'Akheri, Arumeru, Arusha',
    );

    await tester.enterText(find.byKey(const Key('search')), 'kilimanjro');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('result-TZ-REG-KILIMANJARO')), findsOne);
  });
}
