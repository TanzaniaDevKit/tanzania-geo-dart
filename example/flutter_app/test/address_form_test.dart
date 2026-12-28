import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:tanzania_geo_example/main.dart';

Future<void> choose(WidgetTester tester, Finder dropdown, String name) async {
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

Finder dropdownLabelled(String label) =>
    find.widgetWithText(DropdownButtonFormField<String>, label);

void main() {
  testWidgets('region, then district, then ward', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    expect(find.text('Choose a region, a district and a ward.'), findsOne);

    await choose(tester, dropdownLabelled('Region'), 'Arusha');
    await choose(tester, dropdownLabelled('District'), 'Arumeru');
    expect(find.byKey(const Key('address')), findsNothing);
    await choose(tester, dropdownLabelled('Ward'), 'Akheri');

    expect(
      tester.widget<Text>(find.byKey(const Key('address'))).data,
      'Akheri, Arumeru, Arusha',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('stored-id'))).data,
      'Stored as TZ-WRD-ARUSHA-ARUMERU-AKHERI',
    );
  });

  testWidgets('each dropdown offers exactly the children of the one above', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());

    List<String?> offered(String label) => [
      for (final item
          in tester
              .widget<DropdownButton<String>>(
                find.descendant(
                  of: dropdownLabelled(label),
                  matching: find.byType(DropdownButton<String>),
                ),
              )
              .items!)
        item.value,
    ];

    expect(offered('Region'), hasLength(31));
    expect(offered('District'), isEmpty);
    expect(offered('Ward'), isEmpty);

    await choose(tester, dropdownLabelled('Region'), 'Arusha');
    expect(offered('District'), [
      for (final d in TanzaniaGeo.getDistrictsByRegion('TZ-REG-ARUSHA')) d.id,
    ]);
    expect(offered('District'), hasLength(6));
    expect(offered('Ward'), isEmpty);

    await choose(tester, dropdownLabelled('District'), 'Arumeru');
    expect(offered('Ward'), hasLength(53));
    expect(offered('Ward').first, 'TZ-WRD-ARUSHA-ARUMERU-AKHERI');
  });

  testWidgets('changing the region clears the district and the ward', (
    tester,
  ) async {
    String? reported = 'unset';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AddressForm(onChanged: (id) => reported = id)),
      ),
    );
    await choose(tester, dropdownLabelled('Region'), 'Arusha');
    await choose(tester, dropdownLabelled('District'), 'Arumeru');
    await choose(tester, dropdownLabelled('Ward'), 'Akheri');
    expect(reported, 'TZ-WRD-ARUSHA-ARUMERU-AKHERI');

    await choose(tester, dropdownLabelled('Region'), 'Dar es Salaam');
    expect(reported, isNull);
    expect(find.text('Arumeru'), findsNothing);
    expect(find.text('Akheri'), findsNothing);
  });

  testWidgets('search forgives a typing mistake and says where a place is', (
    tester,
  ) async {
    await tester.pumpWidget(const ExampleApp());
    await tester.enterText(find.byKey(const Key('search')), 'morogro');
    await tester.pump();

    expect(find.byKey(const Key('result-TZ-REG-MOROGORO')), findsOne);
    expect(find.text('Region'), findsWidgets);
    expect(find.text('District in Morogoro'), findsOne);

    await tester.enterText(find.byKey(const Key('search')), 'kariakoo');
    await tester.pump();
    expect(find.text('Ward in Ilala, Dar es Salaam'), findsOne);

    await tester.enterText(find.byKey(const Key('search')), 'ma');
    await tester.pump();
    expect(find.byType(ListTile), findsNWidgets(8));

    await tester.enterText(find.byKey(const Key('search')), '');
    await tester.pump();
    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('an identifier that no longer exists is shown as no choice', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SelectedAddress(wardId: 'TZ-WRD-GONE')),
      ),
    );
    expect(find.text('Choose a region, a district and a ward.'), findsOne);
  });
}
