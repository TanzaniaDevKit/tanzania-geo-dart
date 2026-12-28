// The search key. The shared fixtures hold 27 cases; these add the reasoning
// behind them and properties checked over the whole dataset.

import 'package:tanzania_geo/tanzania_geo.dart';
import 'package:test/test.dart';

void main() {
  String key(String value) => TanzaniaGeo.searchKey(value);

  test('the examples in the API contract', () {
    expect(key("Ng'apa"), 'ngapa');
    expect(key('NG’APA'), 'ngapa');
    expect(key('ngapa'), 'ngapa');
    expect(key('Dar es Salaam'), 'dar es salaam');
    expect(key('dar-es-salaam'), 'dar es salaam');
    expect(key('Dule "B"'), 'dule b');
    expect(key('São Tomé'), 'sao tome');
    expect(key('日本'), '');
  });

  test('step 1: combining marks are deleted, not turned into spaces', () {
    expect(key('Sa\u0303o'), 'sao'); // a + combining tilde
    expect(key('e\u0301\u0302'), 'e');
    expect(key('\u0300'), '');
    expect(key('a\u036Fb'), 'ab'); // last of the range
    expect(key('a\u0370b'), 'a b'); // first after it
    expect(key('a\u02FFb'), 'a b'); // last before it
  });

  test('step 2: accented Latin letters are folded, some to two letters', () {
    expect(key('Straße'), 'strasse');
    expect(key('Æsir Œuvre'), 'aesir oeuvre');
    expect(key('İstanbul'), 'istanbul');
    expect(key('Łódź'), 'lodz');
    expect(key('À'), 'a'); // U+00C0, first of the table
    expect(key('ſ'), 's'); // U+017F, last of the table
    expect(key('×÷'), ''); // U+00D7 and U+00F7 are in the range, not letters
  });

  test('step 3: only ASCII letters are lower-cased', () {
    expect(key('ABCXYZ'), 'abcxyz');
    expect(key('a\u212Ab'), 'a b'); // KELVIN SIGN lower-cases to k elsewhere
    expect(key('a\u0424b'), 'a b'); // Cyrillic
    expect(key('@[`{'), ''); // the characters around A-Z and a-z
  });

  test('step 4: apostrophes and quotation marks join their neighbours', () {
    for (final mark in ["'", '"', '‘', '’', 'ʼ', '`', '´']) {
      expect(key('ng${mark}ombe'), 'ngombe', reason: 'mark $mark');
    }
    expect(key("'"), '');
    expect(key("a ' b"), 'a b');
  });

  test('step 5: everything else separates, runs collapse, ends are trimmed',
      () {
    expect(key('  MOROGORO  '), 'morogoro');
    expect(key('Dar  es\tSalaam\n'), 'dar es salaam');
    expect(key('Ushiri/Ikuini'), 'ushiri ikuini');
    expect(key('Oljoro No.5'), 'oljoro no 5');
    expect(key("Mbwemkuru (Machang'anja)"), 'mbwemkuru machanganja');
    expect(key('--a--'), 'a');
    expect(key(''), '');
    expect(key('   '), '');
  });

  test('characters outside the Basic Multilingual Plane separate once', () {
    expect(key('a😀b'), 'a b'); // a surrogate pair is one run
    expect(key('😀'), '');
    expect(key('a\uD83Db'), 'a b'); // a lone surrogate too
  });

  test('digits are kept', () {
    expect(key('A1b2'), 'a1b2');
    expect(key('0123456789'), '0123456789');
  });

  group('over every name in the dataset', () {
    final names = [for (final l in TanzaniaGeo.getAllLocations()) l.name];

    test('the key uses only a-z, 0-9 and single inner spaces', () {
      final shape = RegExp(r'^[a-z0-9]+( [a-z0-9]+)*$');
      for (final name in names) {
        expect(key(name), matches(shape), reason: name);
      }
    });

    test('taking the key of a key changes nothing', () {
      for (final name in names) {
        expect(key(key(name)), key(name), reason: name);
      }
    });

    test('case and surrounding space do not matter', () {
      for (final name in names) {
        expect(key('  ${name.toUpperCase()} '), key(name), reason: name);
        expect(key(name.toLowerCase()), key(name), reason: name);
      }
    });
  });
}
