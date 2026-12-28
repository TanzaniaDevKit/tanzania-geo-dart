# tanzania_geo example: an address form

A small Flutter application built on `tanzania_geo`:

- three dependent dropdowns (region, then district, then ward) that report the
  identifier of the chosen ward;
- the chosen ward shown as a readable address;
- a search box over every region, district and ward that forgives typing
  mistakes.

All of it is in [lib/main.dart](lib/main.dart). Nothing is loaded
asynchronously, so there is no loading state.

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter analyze
flutter test                                    # widget tests and the package's conformance checks
flutter test --platform chrome test/address_form_test.dart
flutter test integration_test -d macos          # or the id of a simulator, emulator or device
```

`integration_test/app_test.dart` runs inside the application on the target: it
runs all 433 shared contract cases there, rebuilds the canonical data files
from the embedded records and compares their checksums, and then drives the
form and the search box.

This folder is not part of the published package.
