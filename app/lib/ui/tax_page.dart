import 'package:flutter/material.dart';

import '../core/tax.dart';
import '../core/types.dart' show Ymd;
import '../data/news.dart';
import '../data/sample.dart';
import '../model.dart';
import 'news_page.dart';
import 'widgets.dart';

/// Yearly figures taken from the sample data, in whole rupees.
TaxInputs sampleTaxInputs({bool parentsSenior = false}) {
  int sum(bool Function(Policy) test) => policies.where(test).fold<int>(0, (a, p) => a + p.premium);
  final selfHealth = sum((p) => p.kind == 'Health' && p.who != 'parents');
  return TaxInputs(
    grossSalary: incomeMonthly * 12,
    epfEmployee: 86400,
    ppf: investments.firstWhere((i) => i.id == 'ppf').amount * 12,
    termPremium: sum((p) => p.kind == 'Term'),
    healthSelf: selfHealth,
    healthParents: sum((p) => p.kind == 'Health' && p.who == 'parents'),
    parentsSenior: parentsSenior,
    npsSelf: investments.firstWhere((i) => i.id == 'nps').amount * 12,
    homeLoanInterest: 204000,
  );
}

class TaxPage extends StatelessWidget {
  const TaxPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tax')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final inp = sampleTaxInputs(parentsSenior: model.parentsSenior);
          final year = model.taxYear;
          final c = compareRegimes(inp, year);
          final rooms = roomLeft(inp);
          final yr = taxRules[year]!;
          final mx = (c.newTax > c.oldTax ? c.newTax : c.oldTax).clamp(1, 1 << 40);
          final days = daysBetween(today, const Ymd(2027, 3, 31));
          final d = c.deductions;
          return ListView(padding: const EdgeInsets.all(16), children: [
            const SampleBanner(),
            Text('Tax year ${c.year} · sample figures', style: t.bodySmall),
            const SizedBox(height: 8),
            Section(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                BigNumber('Your yearly income', rs(inp.grossSalary),
                    small: '${rs(incomeMonthly)} a month, 12 months. Sample: treated as taxable salary. The real app uses your salary slip.'),
                const SizedBox(height: 8),
                Text('Everyday spending such as food, travel and shopping cannot be claimed. PPF, NPS and insurance premiums come from the Own tab, home loan interest from Owe, EPF from your salary slip.',
                    style: t.bodySmall),
              ]),
            ),
            if (!yr.verified)
              Section(
                child: WarnText('The ${c.year} figures are not yet checked against a published source. Treat this comparison as a guide only.'),
              ),
            Section(
              title: 'Which regime costs less',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MoneyLine('New regime', rs(c.newTax), bold: true),
                FillBar(c.newTax / mx, Theme.of(context).colorScheme.primary),
                const SizedBox(height: 8),
                MoneyLine('Old regime', rs(c.oldTax), bold: true),
                FillBar(c.oldTax / mx, Theme.of(context).colorScheme.primary),
                const SizedBox(height: 10),
                Text('The ${c.lower} regime costs about ${rs(c.saving)} less with these sample figures.',
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                Text(
                    c.lower == 'new'
                        ? 'The old regime would win with about ${rs(c.oldNeedsDeductionsOf)} of deductions besides the standard deduction. You have ${rs(d['total']! - d['standard']!)}.'
                        : 'The new regime would need nothing more from you.',
                    style: t.bodySmall),
                const SizedBox(height: 6),
                Text('Salaried people can pick again each year when they file the return. Your employer may ask which regime you want when it deducts tax.',
                    style: t.bodySmall),
              ]),
            ),
            Section(
              title: 'What you can claim in each regime',
              child: Column(children: [
                const MoneyLine('', 'Old  ·  New', bold: true),
                MoneyLine('Standard deduction', '${rs(d['standard']!)}  ·  ${rs(yr.newStd)}'),
                MoneyLine('${yr.sections['80C']}: EPF, PPF, term premium (limit ${rs(limit80c)})', '${rs(d['80C']!)}  ·  none'),
                MoneyLine('${yr.sections['80D']}: health premiums', '${rs(d['80D']!)}  ·  none'),
                MoneyLine('NPS extra (limit ${rs(limit80ccd1b)})', '${rs(d['80CCD(1B)']!)}  ·  none'),
                MoneyLine('Home loan interest (limit ${rs(limitHomeLoanInterest)})', '${rs(d['home_loan_interest']!)}  ·  none'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('My parents are 60 or older'),
                  subtitle: const Text('The health limit for parents is ₹50,000, not ₹25,000.'),
                  value: model.parentsSenior,
                  onChanged: model.setSenior,
                ),
                Text('Home loan principal also counts under 80C, but the app needs your loan statement for the split, so it is not included. Home loan interest here is a sample estimate. HRA needs your rent details and is not shown.',
                    style: t.bodySmall),
              ]),
            ),
            Section(
              title: 'Room left before 31 March 2027',
              subtitle: '$days days left in this tax year. Only the old regime gives these deductions.',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final r in rooms)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r.section, style: t.titleSmall),
                          Text(r.room > 0 ? '${rs(r.room)} of room left' : 'Limit reached', style: t.bodySmall),
                        ]),
                      ),
                      if (r.room > 0)
                        Flexible(child: Text('Old regime tax falls by about ${rs(r.oldRegimeTaxSaved)} if you use it', style: t.bodySmall, textAlign: TextAlign.end)),
                    ]),
                  ),
                Text('These are limits, not advice to invest. Insurance and savings should be bought for their own purpose.', style: t.bodySmall),
              ]),
            ),
            Section(
              title: 'Rules by year',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SegmentedButton<String>(
                  segments: [for (final k in taxRules.keys) ButtonSegment(value: k, label: Text(k))],
                  selected: {year},
                  onSelectionChanged: (s) => model.setTaxYear(s.first),
                ),
                const SizedBox(height: 10),
                Text(yr.law, style: t.titleSmall),
                Text('New regime slabs', style: t.labelLarge),
                ..._slabs(yr, t),
                MoneyLine('Standard deduction (new regime)', rs(yr.newStd)),
                MoneyLine('Rebate', 'up to ${rs(yr.rebateMax)}, for income up to ${rs(yr.rebateLimit)}'),
                const SizedBox(height: 6),
                Text('Section numbers', style: t.labelLarge),
                for (final e in yr.sections.entries) MoneyLine(e.key, e.value),
                const SizedBox(height: 6),
                Text('Old regime', style: t.labelLarge),
                Text('Unchanged: no tax up to ₹2,50,000, then 5%, 20% and 30%. Standard deduction ₹50,000. 80C limit ₹1,50,000. 80D ₹25,000 for you and family and ₹25,000 for parents (₹50,000 if senior). NPS extra ₹50,000.',
                    style: t.bodySmall),
              ]),
            ),
            Card(
              child: ListTile(
                title: const Text('Next Budget'),
                subtitle: const Text('Rules can change at each Budget, expected in early February 2027. This page updates when they do.'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => NewsNotePage(note: newsNotes.firstWhere((n) => n.id == 'budget')))),
              ),
            ),
            Text('General information, not tax advice. A chartered accountant can confirm what applies to you.', style: t.bodySmall),
          ]);
        },
      ),
    );
  }

  List<Widget> _slabs(YearRules yr, TextTheme t) {
    var prev = 0;
    final out = <Widget>[];
    for (final s in yr.newSlabs) {
      final label = s.upper == null
          ? 'Above ${rs(prev)}'
          : prev == 0
              ? 'Up to ${rs(s.upper!)}'
              : '${rs(prev)} to ${rs(s.upper!)}';
      out.add(MoneyLine(label, s.pct == 0 ? 'Nil' : '${s.pct}%'));
      prev = s.upper ?? prev;
    }
    return out;
  }
}
