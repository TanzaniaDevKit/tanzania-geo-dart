# Security

## Scope

`tanzania_geo` is a data lookup library with no dependencies. It makes no
network requests, reads and writes no files, uses no platform channels or
native code, and does nothing until one of its methods is called.

Worth reporting:

- Input to any public method that causes excessive CPU or memory use.
- A weakness in the build or publish workflow, or in how the embedded dataset is
  verified.
- Any credential committed by mistake.

A wrong place name is a data issue. Report it to the
[data repository](https://github.com/TanzaniaDevKit/tanzania-geo-data/issues/new/choose).

## Using it safely

- Names in the dataset are plain text. Flutter's `Text` widget shows them as
  they are; escape them yourself if you put them into HTML, SQL or a URL.
- An identifier received from a client or read from storage is untrusted
  input. Look it up (`getWardById` returns `null` for anything unknown), and
  check that a ward, district and region agree with each other before saving
  them together.
- Give a search box a `limit`. A fuzzy search over every level takes a few
  milliseconds on a phone; run on every keystroke of a very fast typist, that
  is still far below one frame, but a server answering many users should also
  limit the length of the query it accepts.

## Reporting

Please do not open a public issue. Use **Security → Report a vulnerability** in
this repository (GitHub private vulnerability reporting). The report is visible
only to the maintainers.

## Supply chain

- The embedded dataset is verified against SHA-256 checksums on every CI run,
  and the tests rebuild the canonical files from the decoded records and
  compare checksums, on every platform.
- The package has no runtime dependencies. Its three development dependencies
  (`test`, `lints`, `crypto`) are published by the Dart team.
- Publishing uses pub.dev's automated publishing from GitHub Actions (OIDC); no
  long-lived token exists. It is switched off: `pubspec.yaml` says
  `publish_to: none`.
