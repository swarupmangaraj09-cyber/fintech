import 'types.dart';

/// One month in three numbers: income, spent, invested, and what is left.

const spendCategories = ['loans', 'food', 'shop', 'bills', 'transport', 'other', 'health'];

class MonthSummary {
  final int incomePaise, spentPaise, investedPaise, leftPaise;
  final bool overspent;
  final Map<String, int> spentByCategory;
  final Map<String, int> investedByKind;
  final String pctSpent, pctInvested, pctLeft; // one decimal, income = 100%
  final List<Classified> needsATap;
  const MonthSummary({
    required this.incomePaise,
    required this.spentPaise,
    required this.investedPaise,
    required this.leftPaise,
    required this.overspent,
    required this.spentByCategory,
    required this.investedByKind,
    required this.pctSpent,
    required this.pctInvested,
    required this.pctLeft,
    required this.needsATap,
  });
}

/// part / whole as a percent with one decimal, rounded half up, using whole numbers only.
String _pct(int part, int whole) {
  if (whole <= 0) return '0.0';
  final tenths = (part * 2000 + whole) ~/ (2 * whole);
  return '${tenths ~/ 10}.${tenths % 10}';
}

/// Totals for one calendar month. Transfers (card bill payments, own-account moves) and refunds
/// are not counted as spending or income. If spending plus investing is more than income, `left`
/// is negative and `overspent` is true: never hidden.
MonthSummary monthSummary(List<Classified> items, int year, int month, {int? incomeOverridePaise}) {
  var income = 0;
  final spentBy = <String, int>{};
  final invBy = <String, int>{};
  final unsorted = <Classified>[];
  for (final c in items) {
    final d = c.txn.day;
    if (d.y != year || d.m != month) continue;
    switch (c.kind) {
      case 'income':
        income += c.txn.amountPaise;
      case 'spent':
        spentBy[c.category!] = (spentBy[c.category!] ?? 0) + c.txn.amountPaise;
      case 'invested':
        invBy[c.category!] = (invBy[c.category!] ?? 0) + c.txn.amountPaise;
      case 'unsorted':
        unsorted.add(c);
    }
  }
  if (incomeOverridePaise != null) income = incomeOverridePaise;
  final spent = spentBy.values.fold<int>(0, (a, b) => a + b);
  final invested = invBy.values.fold<int>(0, (a, b) => a + b);
  final left = income - spent - invested;
  return MonthSummary(
    incomePaise: income,
    spentPaise: spent,
    investedPaise: invested,
    leftPaise: left,
    overspent: left < 0,
    spentByCategory: {
      for (final k in spendCategories)
        if (spentBy.containsKey(k)) k: spentBy[k]!
    },
    investedByKind: invBy,
    pctSpent: _pct(spent, income),
    pctInvested: _pct(invested, income),
    pctLeft: left > 0 ? _pct(left, income) : '0.0',
    needsATap: unsorted,
  );
}
