import 'types.dart';

/// Decides whether a transaction is income, spending or investing, and which category.
/// First match wins, in this order: card-bill payment (a transfer, so spending is never
/// counted twice), investing, loan EMI, plain keywords, otherwise "other".
/// Credits count as income only when they clearly are; anything else is "unsorted" and
/// the app asks the person once, with a single tap.

RegExp _re(String p) => RegExp(p, caseSensitive: false);

final _cardBill = _re(
    r'credit card (?:bill|payment)|cc (?:bill|payment)|card bill|card payment|payment received.*card|billdesk.*card');
final _self = _re(r'\bself\b|own account|to own|own a/c');
final _invest = <(String, RegExp)>[
  ('ppf', _re(r'\bppf\b|public provident')),
  ('nps', _re(r'\bnps\b|national pension|protean|kfintech nps')),
  ('sip', _re(r'\bsip\b|mutual fund|\bmf\b|zerodha coin|groww|kuvera|indian clearing corp|icclt|bse star|nse clearing|smallcase')),
];
final _loan = _re(
    r'\bemi\b|loan|\bnach\b.*(?:housing|finance|bajaj)|housing finance|home loan|personal loan|car loan');
final _spend = <(String, RegExp)>[
  ('food', _re(r'swiggy|zomato|bigbasket|blinkit|zepto|dmart|grocer|supermarket|restaurant|cafe|kitchen|bakery|food|mess\b|dominos|mcdonald|starbucks')),
  ('transport', _re(r'uber|\bola\b|rapido|irctc|petrol|fuel|bpcl|hpcl|indian oil|iocl|fastag|metro|redbus|parking|toll')),
  ('shop', _re(r'amazon|flipkart|myntra|ajio|nykaa|meesho|decathlon|lifestyle|reliance retail|croma|shopping')),
  ('health', _re(r'pharmacy|medplus|apollo|1mg|pharmeasy|hospital|clinic|diagnostic|lab\b|doctor|dental|netmeds')),
  ('bills', _re(r'electric|bescom|msedcl|tneb|water|\bgas\b|piped|airtel|\bjio\b|vodafone|\bvi\b|bsnl|broadband|fiber|dth|tata play|recharge|insurance|premium|lic\b|society|maintenance|netflix|spotify|prime video|hotstar')),
];
final _income = _re(r'salary|\bsal\b|payroll|interest|dividend|\brent\b|stipend|pension|bonus');
final _refund = _re(r'refund|reversal|reversed|cashback|chargeback');

Classified classify(Txn t) {
  final text = '${t.party} ${t.raw}';
  if (t.direction == 'credit') {
    if (_refund.hasMatch(text)) return Classified(t, 'refund', null, 'looks like a refund or cashback');
    if (_income.hasMatch(text)) return Classified(t, 'income', null, 'looks like salary, interest or similar');
    if (_cardBill.hasMatch(text)) return Classified(t, 'transfer', null, 'card bill payment received');
    return Classified(t, 'unsorted', null, 'money in, not clearly income: ask the person');
  }
  if (_cardBill.hasMatch(text)) {
    return Classified(t, 'transfer', null, 'credit card bill: spending already counted when the card was used');
  }
  if (_self.hasMatch(t.party) || _self.hasMatch(t.raw)) {
    return Classified(t, 'transfer', null, 'moved between your own accounts');
  }
  for (final (sub, rx) in _invest) {
    final m = rx.firstMatch(text);
    if (m != null) return Classified(t, 'invested', sub, 'matched investing word: ${m[0]!.toLowerCase()}');
  }
  if (_loan.hasMatch(text)) return Classified(t, 'spent', 'loans', 'loan EMI');
  for (final (cat, rx) in _spend) {
    final m = rx.firstMatch(text);
    if (m != null) return Classified(t, 'spent', cat, 'matched ${m[0]!.toLowerCase()}');
  }
  return Classified(t, 'spent', 'other', 'no match, counted as other');
}
