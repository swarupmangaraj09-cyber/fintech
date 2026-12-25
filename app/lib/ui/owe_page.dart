import 'package:flutter/material.dart';

import '../data/sample.dart';
import '../model.dart';
import 'colors.dart';
import 'widgets.dart';

class OwePage extends StatefulWidget {
  const OwePage({super.key});

  @override
  State<OwePage> createState() => _OwePageState();
}

class _OwePageState extends State<OwePage> {
  bool year = false;
  int sel = 11;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final owed = loans.fold<int>(0, (a, l) => a + l.balance) + payments.first.amount;
    final use = payments.first.amount / cardLimit;
    final sorted = [...payments]..sort((a, b) => a.due.compareTo(b.due));
    return Scaffold(
      appBar: AppBar(title: const Text('What I owe')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          const SampleBanner(),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Now')),
              ButtonSegment(value: true, label: Text('Past 12 months')),
            ],
            selected: {year},
            onSelectionChanged: (s) => setState(() => year = s.first),
          ),
          const SizedBox(height: 12),
          if (!year) ...[
            Section(child: BigNumber('Total you owe', rs(owed))),
            Section(
              title: 'Payments due',
              subtitle: 'Pay each one by its date.',
              child: Column(children: [
                for (final p in sorted) _payment(p, t),
              ]),
            ),
            Section(
              title: 'Loans',
              child: Column(children: [
                for (final l in loans) ...[
                  MoneyLine(l.name, rs(l.balance), bold: true),
                  Align(
                      alignment: Alignment.centerLeft,
                      child: Text('EMI ${rs(l.emi)} a month · ${l.note}', style: t.bodySmall)),
                  const SizedBox(height: 6),
                ],
              ]),
            ),
            Section(
              title: 'Credit card use',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${rs(payments.first.amount)} of your ${rs(cardLimit)} limit, about ${(use * 100).toStringAsFixed(1)}%.'),
                const SizedBox(height: 6),
                FillBar(use, spentColor),
                const SizedBox(height: 8),
                Text(
                    'A common rule of thumb is to stay under about 30% of the limit. Banks often report your balance as of the statement date, so paying the card down before it can show a lower balance.',
                    style: t.bodySmall),
              ]),
            ),
            Section(
              title: 'What helps your credit score',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (i, s) in const [
                  'Pay every bill and EMI by its due date. Payment history is the biggest part of a score.',
                  'Keep card use low compared with your limit, and pay the full bill rather than the minimum.',
                  'Avoid applying for several loans or cards close together. Each application is recorded.',
                ].indexed)
                  Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('${i + 1}. $s')),
                const SizedBox(height: 6),
                Text(
                    'The app does not show or predict your score. Paying on time helps, but nobody can promise how much a score will change. Your score comes from the credit bureaus.',
                    style: t.bodySmall),
              ]),
            ),
          ] else
            Section(
              title: 'Total you owe, each month',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MonthLine(
                    values: owedYear,
                    selected: sel,
                    onSelect: (i) => setState(() => sel = i),
                    color: Theme.of(context).colorScheme.onSurface,
                    label: 'Total owed'),
                MonthDetail(values: owedYear, selected: sel, what: 'owed'),
                const Divider(),
                MoneyLine('Home loan left', rs(homeBal[sel])),
                MoneyLine('Personal loan left', rs(plBal[sel])),
                MoneyLine('Credit card bill', rs(cardBill[sel])),
                Text('Loan balances going down month by month means you are paying them off.', style: t.bodySmall),
              ]),
            ),
        ]),
      ),
    );
  }

  Widget _payment(Payment p, TextTheme t) {
    final days = daysBetween(today, p.due);
    final paid = model.paid.contains(p.id);
    final d = dueText(days);
    final why = p.id == 'card'
        ? 'Pay the full bill by this date: no interest and no late mark on your credit report.'
        : 'Pay by this date: it counts as on time on your credit report.';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p.name, style: t.titleSmall),
              Text('Pay by ${dayLabel(p.due)} · ${rs(p.amount)}', style: t.bodySmall),
            ]),
          ),
          if (paid)
            const Text('Paid on time', style: TextStyle(color: incomeColor, fontWeight: FontWeight.w700))
          else if (d.urgent)
            Text('Due ${d.text}', style: const TextStyle(color: warnColor, fontWeight: FontWeight.w700))
          else
            Text(d.text, style: t.bodySmall),
        ]),
        Text(why, style: t.bodySmall),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => model.togglePaid(p.id),
            child: Text(paid ? 'Paid' : 'Mark paid'),
          ),
        ),
      ]),
    );
  }
}
