import '../core/summary.dart';
import '../core/types.dart';
import 'sample.dart' as sample;
import 'sample.dart' show CatData, Invest, Tx, monthNames, sampleMonths;
import 'stored.dart';

const categoryNames = <String, String>{
  'loans': 'Loans and EMIs',
  'food': 'Food',
  'shop': 'Shopping',
  'bills': 'Bills',
  'transport': 'Transport',
  'other': 'Other',
  'health': 'Health',
};

const investNames = <String, String>{'sip': 'Mutual fund SIP', 'ppf': 'PPF', 'nps': 'NPS'};

int _rupees(int paise) => (paise + 50) ~/ 100;

/// How the person's own choice is looked up: by payee, or by the single payment when the
/// message had no payee.
String choiceKey(StoredTxn t) {
  final p = t.party.toLowerCase().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).join(' ');
  return p.isEmpty ? 'id:${t.id}' : 'party:$p';
}

/// Choices: "spent:<category>", "invested:<kind>", "income", "skip" (not counted).
/// A choice that does not fit the direction of the payment is ignored.
Classified applyChoice(StoredTxn t, String? choice) {
  final c = t.toClassified();
  if (choice == null) return c;
  final debit = t.direction == 'debit';
  const mine = 'you chose this';
  if (choice == 'skip') return Classified(c.txn, 'transfer', null, 'you said this is not spending or income');
  if (choice == 'income' && !debit) return Classified(c.txn, 'income', null, mine);
  if (debit && choice.startsWith('spent:')) {
    final cat = choice.substring(6);
    if (spendCategories.contains(cat)) return Classified(c.txn, 'spent', cat, mine);
  }
  if (debit && choice.startsWith('invested:')) {
    final kind = choice.substring(9);
    if (investNames.containsKey(kind)) return Classified(c.txn, 'invested', kind, mine);
  }
  return c;
}

/// A line the screens show: when, what, how much, and (for real payments) which one it is.
class LeftOut {
  final StoredTxn txn;
  final String reason;
  const LeftOut(this.txn, this.reason);
}

/// Everything the screens show, worked out in one place. Either the sample figures or the
/// person's own payments read from their bank messages.
class Ledger {
  final bool real;
  final Ymd today;
  final List<(int, int)> months; // twelve months, oldest first, the last is this month
  final MonthSummary summary;
  final List<CatData> categories;
  final Map<String, List<int>> yearly; // rupees a month, by category
  final List<Invest> investments;
  final Map<String, int> spentPaise; // this month, by category
  final List<StoredTxn> needsATap; // money in this month that is not clearly income
  final List<LeftOut> leftOut; // this month, not counted as spending or income
  final Map<String, StoredTxn> byId;

  const Ledger._({
    required this.real,
    required this.today,
    required this.months,
    required this.summary,
    required this.categories,
    required this.yearly,
    required this.investments,
    required this.spentPaise,
    required this.needsATap,
    required this.leftOut,
    required this.byId,
  });

  String categoryName(String id) => categoryNames[id] ?? id;

  List<int> get investedAll => [for (var i = 0; i < 12; i++) investments.fold<int>(0, (a, v) => a + v.year[i])];

  factory Ledger.sample() => Ledger._(
        real: false,
        today: sample.today,
        months: sampleMonths,
        summary: sample.sampleSummary(),
        categories: sample.categories,
        yearly: sample.yearly,
        investments: sample.investments,
        spentPaise: {for (final c in sample.categories) c.id: c.amount * 100},
        needsATap: const [],
        leftOut: const [],
        byId: const {},
      );

  static List<(int, int)> last12(Ymd now) => [
        for (var i = 11; i >= 0; i--)
          (() {
            final idx = now.y * 12 + (now.m - 1) - i;
            return (idx ~/ 12, idx % 12 + 1);
          })(),
      ];

  factory Ledger.fromStored(List<StoredTxn> txns, Map<String, String> choices, Ymd now) {
    final months = last12(now);
    final all = [for (final t in txns) (t, applyChoice(t, choices[choiceKey(t)]))];
    final cur = months.last;

    int slot(Ymd d) => months.indexWhere((m) => m.$1 == d.y && m.$2 == d.m);

    final catYear = {for (final k in spendCategories) k: List<int>.filled(12, 0)};
    final invYear = {for (final k in investNames.keys) k: List<int>.filled(12, 0)};
    for (final (_, c) in all) {
      final s = slot(c.txn.day);
      if (s < 0) continue;
      if (c.kind == 'spent' && catYear.containsKey(c.category)) {
        catYear[c.category!]![s] += c.txn.amountPaise;
      } else if (c.kind == 'invested' && invYear.containsKey(c.category)) {
        invYear[c.category!]![s] += c.txn.amountPaise;
      }
    }

    final summary = monthSummary([for (final (_, c) in all) c], cur.$1, cur.$2);
    final yearlyR = {for (final e in catYear.entries) e.key: [for (final p in e.value) _rupees(p)]};

    final thisMonth = [
      for (final (t, c) in all)
        if (c.txn.day.y == cur.$1 && c.txn.day.m == cur.$2) (t, c),
    ]..sort((a, b) => b.$2.txn.day.compareTo(a.$2.txn.day));

    String label(Ymd d) => '${d.d} ${monthNames[d.m - 1]}';
    String what(StoredTxn t) => t.party.isEmpty ? 'Payment' : t.party;

    final cats = <CatData>[];
    for (final k in spendCategories) {
      final has = yearlyR[k]!.any((v) => v > 0);
      if (!has) continue;
      cats.add(CatData(k, categoryNames[k]!, _rupees(summary.spentByCategory[k] ?? 0), [
        for (final (t, c) in thisMonth)
          if (c.kind == 'spent' && c.category == k) Tx(label(c.txn.day), what(t), _rupees(t.amountPaise), id: t.id),
      ]));
    }
    cats.sort((a, b) => b.amount.compareTo(a.amount));

    final invs = <Invest>[];
    for (final k in investNames.keys) {
      if (!invYear[k]!.any((v) => v > 0)) continue;
      final y = [for (final p in invYear[k]!) _rupees(p)];
      invs.add(Invest(k, investNames[k]!, y.last, y));
    }

    return Ledger._(
      real: true,
      today: now,
      months: months,
      summary: summary,
      categories: cats,
      yearly: yearlyR,
      investments: invs,
      spentPaise: Map.of(summary.spentByCategory),
      needsATap: [
        for (final (t, c) in thisMonth)
          if (c.kind == 'unsorted') t,
      ],
      leftOut: [
        for (final (t, c) in thisMonth)
          if (c.kind == 'transfer' || c.kind == 'refund') LeftOut(t, c.why),
      ],
      byId: {for (final t in txns) t.id: t},
    );
  }
}
