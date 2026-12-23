/// Old regime vs new regime, from the person's own numbers. Same rules as core/fm_core/tax.py.
/// All money is whole rupees (int). Tax is worked out in hundredths of a rupee ("scaled")
/// so percentages and the 4% cess never need decimals, then rounded half up.
///
/// Not covered yet (the app must say so): HRA, LTA, employer NPS under 80CCD(2),
/// capital gains, surcharge above Rs 50 lakh, senior-citizen slabs.
library;

class Slab {
  final int? upper; // null = no upper limit
  final int pct;
  const Slab(this.upper, this.pct);
}

const _new2526 = [
  Slab(400000, 0), Slab(800000, 5), Slab(1200000, 10), Slab(1600000, 15),
  Slab(2000000, 20), Slab(2400000, 25), Slab(null, 30),
];
const _old = [Slab(250000, 0), Slab(500000, 5), Slab(1000000, 20), Slab(null, 30)];

class YearRules {
  final List<Slab> newSlabs;
  final int rebateLimit, rebateMax, newStd;
  final String law;
  final bool verified;
  final Map<String, String> sections;
  const YearRules(this.newSlabs, this.rebateLimit, this.rebateMax, this.newStd, this.law, this.verified, this.sections);
}

const taxRules = <String, YearRules>{
  '2026-27': YearRules(_new2526, 1200000, 60000, 75000, 'Income-tax Act 2025 (from 1 April 2026)', true,
      {'80C': 'Section 123', '80D': 'Section 126', '80CCD': 'Section 124', 'New regime': 'Section 202'}),
  '2025-26': YearRules(_new2526, 1200000, 60000, 75000, 'Income-tax Act 1961', true,
      {'80C': 'Section 80C', '80D': 'Section 80D', '80CCD': 'Section 80CCD', 'New regime': 'Section 115BAC'}),
  '2024-25': YearRules(
      [Slab(300000, 0), Slab(700000, 5), Slab(1000000, 10), Slab(1200000, 15), Slab(1500000, 20), Slab(null, 30)],
      700000, 25000, 75000, 'Income-tax Act 1961', false,
      {'80C': 'Section 80C', '80D': 'Section 80D', '80CCD': 'Section 80CCD', 'New regime': 'Section 115BAC'}),
};

const oldStd = 50000;
const limit80c = 150000;
const limit80dSelf = 25000;
const limit80dParents = 25000;
const limit80dParentsSenior = 50000;
const limit80ccd1b = 50000;
const limitHomeLoanInterest = 200000;

/// Sum of (rupees in each slab x percent). This is the tax in hundredths of a rupee.
int _slabScaled(int taxable, List<Slab> slabs) {
  var tax = 0, prev = 0;
  for (final s in slabs) {
    if (taxable > prev) {
      final top = s.upper == null ? taxable : (taxable < s.upper! ? taxable : s.upper!);
      tax += (top - prev) * s.pct;
    }
    if (s.upper == null || taxable <= s.upper!) break;
    prev = s.upper!;
  }
  return tax;
}

/// Add 4% cess and round to whole rupees, half up. [scaled] is in hundredths of a rupee.
int _withCess(int scaled) => (scaled * 104 * 2 + 10000) ~/ 20000;

int newRegimeTax(int taxable, [String year = '2026-27']) {
  final r = taxRules[year]!;
  var s = _slabScaled(taxable, r.newSlabs);
  if (taxable <= r.rebateLimit) {
    s = s - r.rebateMax * 100;
    if (s < 0) s = 0;
  } else {
    final cap = (taxable - r.rebateLimit) * 100; // marginal relief
    if (cap < s) s = cap;
  }
  return _withCess(s);
}

int oldRegimeTax(int taxable) {
  var s = _slabScaled(taxable, _old);
  if (taxable <= 500000) {
    s = s - 12500 * 100;
    if (s < 0) s = 0;
  }
  return _withCess(s);
}

class TaxInputs {
  final int grossSalary, epfEmployee, ppf, other80c, termPremium, healthSelf, healthParents, npsSelf, homeLoanInterest;
  final bool parentsSenior;
  const TaxInputs({
    required this.grossSalary,
    this.epfEmployee = 0,
    this.ppf = 0,
    this.other80c = 0,
    this.termPremium = 0,
    this.healthSelf = 0,
    this.healthParents = 0,
    this.parentsSenior = false,
    this.npsSelf = 0,
    this.homeLoanInterest = 0,
  });

  /// Reads the same names the Python version uses.
  factory TaxInputs.fromJson(Map<String, dynamic> j) => TaxInputs(
        grossSalary: j['gross_salary'] as int,
        epfEmployee: (j['epf_employee'] ?? 0) as int,
        ppf: (j['ppf'] ?? 0) as int,
        other80c: (j['other_80c'] ?? 0) as int,
        termPremium: (j['term_premium'] ?? 0) as int,
        healthSelf: (j['health_self'] ?? 0) as int,
        healthParents: (j['health_parents'] ?? 0) as int,
        parentsSenior: (j['parents_senior'] ?? false) as bool,
        npsSelf: (j['nps_self'] ?? 0) as int,
        homeLoanInterest: (j['home_loan_interest'] ?? 0) as int,
      );
}

int _min(int a, int b) => a < b ? a : b;
int _max(int a, int b) => a > b ? a : b;

Map<String, int> oldDeductions(TaxInputs i) {
  final c80 = _min(limit80c, i.epfEmployee + i.ppf + i.other80c + i.termPremium);
  final d80 = _min(i.healthSelf, limit80dSelf) +
      _min(i.healthParents, i.parentsSenior ? limit80dParentsSenior : limit80dParents);
  final n1b = _min(i.npsSelf, limit80ccd1b);
  final hli = _min(i.homeLoanInterest, limitHomeLoanInterest);
  return {
    'standard': oldStd,
    '80C': c80,
    '80D': d80,
    '80CCD(1B)': n1b,
    'home_loan_interest': hli,
    'total': oldStd + c80 + d80 + n1b + hli,
  };
}

class TaxComparison {
  final String year, law, lower;
  final bool verified;
  final int newTaxable, newTax, oldTaxable, oldTax, saving, oldNeedsDeductionsOf;
  final Map<String, int> deductions;
  const TaxComparison({
    required this.year,
    required this.law,
    required this.verified,
    required this.lower,
    required this.newTaxable,
    required this.newTax,
    required this.oldTaxable,
    required this.oldTax,
    required this.saving,
    required this.oldNeedsDeductionsOf,
    required this.deductions,
  });
}

TaxComparison compareRegimes(TaxInputs i, [String year = '2026-27']) {
  final r = taxRules[year]!;
  final ded = oldDeductions(i);
  final oldTaxable = _max(0, i.grossSalary - ded['total']!);
  final newTaxable = _max(0, i.grossSalary - r.newStd);
  final oldT = oldRegimeTax(oldTaxable);
  final newT = newRegimeTax(newTaxable, year);
  // Smallest deductions (on top of the standard deduction) at which the old regime costs no more than the new.
  var lo = 0, hi = i.grossSalary;
  for (var n = 0; n < 50; n++) {
    final mid = (lo + hi) ~/ 2;
    if (oldRegimeTax(_max(0, i.grossSalary - oldStd - mid)) <= newT) {
      hi = mid;
    } else {
      lo = mid + 1;
    }
  }
  final need = ((lo + 99) ~/ 100) * 100; // rounded UP to the next hundred
  return TaxComparison(
    year: year,
    law: r.law,
    verified: r.verified,
    lower: newT <= oldT ? 'new' : 'old',
    newTaxable: newTaxable,
    newTax: newT,
    oldTaxable: oldTaxable,
    oldTax: oldT,
    saving: (oldT - newT).abs(),
    oldNeedsDeductionsOf: need,
    deductions: ded,
  );
}

class Room {
  final String section;
  final int room, oldRegimeTaxSaved;
  const Room(this.section, this.room, this.oldRegimeTaxSaved);
}

/// How much of each limit is unused, and how much old-regime tax using it would save.
List<Room> roomLeft(TaxInputs i) {
  final ded = oldDeductions(i);
  final taxable = _max(0, i.grossSalary - ded['total']!);
  final base = oldRegimeTax(taxable);
  final seniorCap = i.parentsSenior ? limit80dParentsSenior : limit80dParents;
  final rooms = <(String, int)>[
    ('80C', limit80c - ded['80C']!),
    ('80D', (limit80dSelf - _min(i.healthSelf, limit80dSelf)) + (seniorCap - _min(i.healthParents, seniorCap))),
    ('80CCD(1B)', limit80ccd1b - ded['80CCD(1B)']!),
  ];
  return [
    for (final (name, room) in rooms)
      Room(name, room, room > 0 ? base - oldRegimeTax(_max(0, taxable - room)) : 0),
  ];
}
