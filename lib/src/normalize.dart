import 'generated/data.g.dart' show fold;

/// Returns the normalised form used to match and sort names.
///
/// See `TanzaniaGeo.searchKey`, which is the public entry point.
///
/// The five steps of the API contract are done in one pass over the UTF-16
/// code units, with no `toLowerCase()` and no Unicode normalisation, whose
/// results for unusual input differ between platforms:
///
/// 1. combining marks U+0300–U+036F are deleted;
/// 2. accented Latin letters are replaced using the fold table;
/// 3. `A`–`Z` are lower-cased (ASCII only);
/// 4. apostrophes and quotation marks are deleted;
/// 5. every run of anything else becomes one space, and the ends are trimmed.
///
/// Every character that matters is a single code unit, and both halves of a
/// surrogate pair are separators, so working on code units gives the same
/// result as working on code points.
String searchKey(String value) {
  final key = StringBuffer();
  var separatorPending = false;
  for (var i = 0; i < value.length; i++) {
    final unit = value.codeUnitAt(i);
    String? replacement;
    if ((unit >= 0x61 && unit <= 0x7A) || (unit >= 0x30 && unit <= 0x39)) {
      // a-z, 0-9: kept.
    } else if (unit >= 0x41 && unit <= 0x5A) {
      // A-Z: handled below by adding 32.
    } else if ((unit >= 0x0300 && unit <= 0x036F) || _isQuote(unit)) {
      continue; // Deleted: joins what is on either side.
    } else if (unit >= 0xC0 && unit <= 0x17F && fold.containsKey(unit)) {
      replacement = fold[unit];
    } else {
      separatorPending = true;
      continue;
    }
    if (separatorPending) {
      if (key.isNotEmpty) key.writeCharCode(0x20);
      separatorPending = false;
    }
    if (replacement != null) {
      key.write(replacement);
    } else {
      key.writeCharCode(unit <= 0x5A && unit >= 0x41 ? unit + 32 : unit);
    }
  }
  return key.toString();
}

/// `'` `"` `‘` `’` `ʼ` `` ` `` `´`
bool _isQuote(int unit) =>
    unit == 0x27 ||
    unit == 0x22 ||
    unit == 0x2018 ||
    unit == 0x2019 ||
    unit == 0x02BC ||
    unit == 0x60 ||
    unit == 0xB4;
