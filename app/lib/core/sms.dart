import 'types.dart';

/// Reads Indian bank and card alert messages into transactions.
/// Same rules as core/fm_core/sms.py; test/core_fixtures_test.dart holds both to the same answers.
/// Only completed money movements are read. OTPs, offers, reminders and unpaid bills give null.

RegExp _re(String p) => RegExp(p, caseSensitive: false);

final _skip = _re(
    r'\botp\b|one.time password|will be debited|will be credited|is due|due on|due date|'
    r'minimum amount due|total amount due|pre-?approved|congratulations|offer|'
    r'request (?:received|for)|mandate|failed|declined|unsuccessful|not successful');
final _amount = _re(r'(?:rs\.?|inr|₹)\s*(\d[\d,]*(?:\.\d{1,2})?)');
const _maxRupeeDigits = 12;
final _out = _re(r'\b(debited|spent|withdrawn|paid|purchase of|sent)\b');
final _in = _re(r'\b(credited|received|deposited)\b');
final _acct = _re(r'(?:a/c|acct|account|card)\s*(?:no\.?)?\s*[x\*]*\s*([x\*]*\d{3,4})');
final _party = <RegExp>[
  _re(r'\bat\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\s+on\b|\.|,|\s+via\b|\s+ref\b|$)'),
  _re(r'\b(?:trf to|transfer to|paid to|to)\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\.|,|\s+ref\b|\s+upi\b|\s+on\b|$)'),
  _re(r'\b(?:from|by)\s+([A-Za-z0-9][\w &.\-*@]{1,40}?)(?=\.|,|\s+ref\b|\s+upi\b|\s+on\b|\s+info\b|$)'),
  _re(r'\binfo[:\-]\s*([A-Za-z0-9][\w &.\-*/@]{1,40}?)(?=\.|,|$)'),
];
final _dateNum = RegExp(r'\b(\d{1,2})[-/](\d{1,2})[-/](\d{2}|\d{4})\b');
final _dateName = RegExp(r'\b(\d{1,2})[-\s]?([A-Za-z]{3})[a-z]*[-\s]?(\d{2}|\d{4})\b');
const _months = ['jan', 'feb', 'mar', 'apr', 'may', 'jun', 'jul', 'aug', 'sep', 'oct', 'nov', 'dec'];

Ymd? _parseDate(String text, Ymd? fallback) {
  int d, mo, y;
  var m = _dateNum.firstMatch(text);
  if (m != null) {
    d = int.parse(m[1]!);
    mo = int.parse(m[2]!);
    y = int.parse(m[3]!);
  } else {
    m = _dateName.firstMatch(text);
    if (m == null) return fallback;
    final idx = _months.indexOf(m[2]!.toLowerCase());
    if (idx < 0) return fallback;
    d = int.parse(m[1]!);
    mo = idx + 1;
    y = int.parse(m[3]!);
  }
  if (y < 100) y += 2000;
  return Ymd.tryCreate(y, mo, d) ?? fallback;
}

/// "1,250.5" -> 125050 paise. One decimal digit means tenths of a rupee.
int _toPaise(String s) {
  final clean = s.replaceAll(',', '');
  final parts = clean.split('.');
  final rupees = int.parse(parts[0]);
  var paise = 0;
  if (parts.length > 1) {
    final f = parts[1];
    paise = int.parse(f.length == 1 ? '${f}0' : f);
  }
  return rupees * 100 + paise;
}

String _strip(String s, String chars) {
  var a = 0, b = s.length;
  while (a < b && chars.contains(s[a])) {
    a++;
  }
  while (b > a && chars.contains(s[b - 1])) {
    b--;
  }
  return s.substring(a, b);
}

/// Returns a [Txn], or null if the message is not a completed money movement.
/// [received] is the day the phone got the message, used when the text has no date.
Txn? parseSms(String text, {Ymd? received}) {
  final t = text.trim().split(RegExp(r'\s+')).join(' ');
  if (_skip.hasMatch(t)) return null;
  final amt = _amount.firstMatch(t);
  if (amt == null) return null;
  final amtText = amt[1]!;
  if (amtText.replaceAll(',', '').split('.')[0].length > _maxRupeeDigits) return null;
  final out = _out.firstMatch(t);
  final inn = _in.firstMatch(t);
  String direction;
  if ((out != null) == (inn != null)) {
    if (out == null) return null;
    direction = out.start < inn!.start ? 'debit' : 'credit';
  } else {
    direction = out != null ? 'debit' : 'credit';
  }
  final day = _parseDate(t, received);
  if (day == null) return null;
  final acct = _acct.firstMatch(t);
  var party = '';
  final rest = t.substring(amt.end);
  for (final rx in _party) {
    final m = rx.firstMatch(rest);
    if (m != null) {
      party = _strip(m[1]!, ' .');
      break;
    }
  }
  final source = RegExp(r'\bcard\b', caseSensitive: false).hasMatch(t) ? 'card' : 'bank';
  return Txn(
    day: day,
    amountPaise: _toPaise(amtText),
    direction: direction,
    source: source,
    party: party,
    account: acct == null ? null : _strip(acct[1]!, 'xX*'),
    raw: text,
  );
}
