# Contributing

Thank you for helping to improve TanzaniaGeo. It is a free, community-driven
project, and contributions of every kind are welcome: bug fixes, improvements,
tests, documentation, and integrations built on this package.

## Ways to contribute

| You want to | Do this |
|---|---|
| Report a bug in this package | Open an issue with the *Bug report* template |
| Suggest an improvement or a new feature | Open an issue with the *Feature request* template |
| Report a wrong, missing or misplaced place name | Open a _Data correction_ issue in [tanzania-geo-data](https://github.com/TanzaniaDevKit/tanzania-geo-data/issues/new/choose) |
| Fix or add something yourself | Open a pull request; the sections below say what it needs |
| Report a security problem | Follow [SECURITY.md](SECURITY.md); do not open a public issue |

## Where a change belongs

| You want to change | Where |
|---|---|
| A place name, a missing or misplaced ward | The data repository, `tanzania-geo-data`. Never here. |
| What a method returns, how search ranks, how names match | The API contract in the data repository first (`docs/api-contract.md`), then every SDK. |
| Dart-specific behaviour: types, packaging, performance, docs | Here. |
| Flutter widgets | Not here. This package has no Flutter dependency, so that it also works in servers and command-line tools. `example/flutter_app` shows how little code a form needs. |

`data/`, `lib/src/generated/data.g.dart` and `test/support/contract.g.dart` are
produced by scripts. A pull request that edits them by hand will fail CI.

## Working on the code

```bash
dart pub get
dart run tool/check.dart          # everything CI runs on the Dart VM
dart run tool/check.dart --web    # the same, then the tests in Chrome as JavaScript and as WebAssembly
```

Or one step at a time:

| Command | Does |
|---|---|
| `dart run tool/sync_data.dart --verify` | Vendored dataset matches its checksums |
| `dart run tool/generate_data.dart --check` | Generated sources are current |
| `dart format --output=none --set-exit-if-changed lib test tool example/main.dart` | Formatting |
| `dart analyze --fatal-infos` | Static analysis |
| `dart test` | Tests on the VM |
| `dart test -p chrome` and `dart test -p chrome -c dart2wasm` | Tests in a browser |
| `dart run tool/check_package.dart` | What would be published; a new project that uses it |
| `dart run tool/fault_injection.dart` | Deliberate mistakes in the library; the tests must catch each one |
| `dart run tool/compare_sdks.dart` | Same answers as the JavaScript, Python and PHP SDKs, if they are checked out beside this folder |
| `dart doc --dry-run` | API documentation builds without warnings |

The Flutter example has its own checks, run from `example/flutter_app`:
`flutter analyze`, `flutter test`, and `flutter test integration_test -d <device>`.

Requirements for a change:

- `dart run tool/check.dart --web` passes.
- New behaviour has a test. Shared behaviour is tested by the contract cases
  (`test/contract_test.dart`); Dart-specific behaviour goes in
  `test/api_test.dart` or `test/models_test.dart`. A test that needs the file
  system goes in `test/tooling_test.dart`, which is the only file marked
  `@TestOn('vm')`; everything else must also pass in a browser.
- A change to how results are computed comes with a new entry in
  `tool/fault_injection.dart`: the opposite mistake, which a test must catch.
- No dependencies, and no `dart:io`, `dart:html`, `dart:ffi` or other platform
  library under `lib/`. `test/tooling_test.dart` fails otherwise.
- Every public member has a documentation comment (enforced by the analyzer).
- The code must run on Dart 3.0. CI tests the oldest supported SDK, the newest,
  and several between; do not use a newer language feature without raising the
  constraint in `pubspec.yaml` and the table in `README.md`.
- Nothing is done at start-up. Each level is decoded when first asked for.

## Updating the dataset

1. A new dataset release is made in the data repository.
2. `dart run tool/sync_data.dart` copies it into `data/` and verifies every
   checksum.
3. `dart run tool/generate_data.dart` regenerates the two generated files.
4. Update the pinned versions and checksums in `test/data_test.dart` and
   `test/tooling_test.dart`, the version table in `README.md`, and
   `CHANGELOG.md`. These are edited by hand on purpose: a new dataset should
   never arrive unnoticed.
5. Run every check.

Until the data repository publishes tagged releases, `sync_data.dart` reads a
local checkout (`../tanzania-geo-data` or `$TANZANIA_GEO_DATA_DIR`). It should
be changed to fetch a tagged release once one exists.

## Versioning

| Change | Version |
|---|---|
| A method or class removed or renamed; a result changes for the same data | major |
| New method or option; a new dataset minor version | minor |
| Fixes, documentation, performance | patch |
| A new dataset major version (identifiers retired or moved) | major |

The version is written in two places that must agree: `pubspec.yaml` and
`TanzaniaGeo.version`. A test compares them.

## Releasing

A release is a deliberate step taken by a maintainer. Nothing publishes on its own.

1. The status of the bundled dataset is settled in the data repository, the
   new `data/dataset.json` is synced here, and `DATA-NOTICE.md` says so. The MIT
   License of the software does not cover the dataset.
2. `LICENSE` is the MIT License, and `DATA-NOTICE.md` is present.
3. In `pubspec.yaml`, remove `publish_to: none`.
4. Set the version in `pubspec.yaml` and `TanzaniaGeo.version`, date its section
   in `CHANGELOG.md`, and remove the "not published" notice from `README.md`.
5. `dart run tool/check.dart --web`, then
   `dart run tool/check_release.dart v<version>`. It must print "is ready".
   Today it refuses.
6. First release only: publish once by hand with `dart pub publish`, then enable
   automated publishing for the repository on the package's pub.dev admin page,
   with the tag pattern `v{{version}}`.
7. Commit, tag `v<version>`, push the tag.

Pushing a tag runs `.github/workflows/publish.yml`, which repeats every check
and then publishes with pub.dev's OIDC-based automated publishing, behind a
GitHub environment that can require a reviewer. No pub.dev credential is stored
in the repository.

## Conduct and security

See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) and [SECURITY.md](SECURITY.md).
