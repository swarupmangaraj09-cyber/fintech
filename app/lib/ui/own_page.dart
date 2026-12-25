import 'package:flutter/material.dart';

import '../data/news.dart';
import '../data/sample.dart';
import '../model.dart';
import 'colors.dart';
import 'news_page.dart';
import 'widgets.dart';

class OwnPage extends StatefulWidget {
  const OwnPage({super.key});

  @override
  State<OwnPage> createState() => _OwnPageState();
}

class _OwnPageState extends State<OwnPage> {
  bool year = false;
  int sel = 11;
  String invSel = 'all';
  String assetSel = 'home';

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final worth = netWorthYear();
    return Scaffold(
      appBar: AppBar(title: const Text('What I own')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Now')),
              ButtonSegment(value: true, label: Text('Past 12 months')),
            ],
            selected: {year},
            onSelectionChanged: (s) => setState(() => year = s.first),
          ),
          const SizedBox(height: 12),
          if (!year) ..._now(t, worth) else ..._year(t, worth),
        ]),
      ),
    );
  }

  List<Widget> _now(TextTheme t, List<int> worth) => [
        Section(sample: true, child: BigNumber('What you own minus what you owe', rs(worth.last))),
        Section(
          title: 'Invested this month',
          subtitle: 'Putting money into investments is not spending.',
          child: Column(children: [
            if (model.ledger.investments.isEmpty) const Text('No investing found this month.'),
            for (final i in model.ledger.investments) MoneyLine(i.name, rs(i.amount), dot: investedColor),
            const Divider(),
            MoneyLine('Total', rs(model.ledger.investments.fold<int>(0, (a, i) => a + i.amount)), bold: true),
          ]),
        ),
        Section(
          sample: true,
          title: 'Things you own',
          child: Column(children: [for (final a in assets) MoneyLine(a.name, rs(a.amount))]),
        ),
        Section(
          sample: true,
          title: 'Insurance',
          subtitle: 'Term, health, car and home, with a reminder before each renewal.',
          child: Column(children: [for (final p in policies) _policy(p, t)]),
        ),
      ];

  Widget _policy(Policy p, TextTheme t) {
    final days = daysBetween(today, p.renews);
    final soon = days <= 60;
    final urgent = days <= 30;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('${p.kind}: ${p.name}', style: t.titleSmall)),
          Text('Renews in $days days', style: TextStyle(color: urgent ? warnColor : null, fontWeight: soon ? FontWeight.w700 : null)),
        ]),
        Text('Cover ${rs(p.cover)} · premium ${rs(p.premium)} a year · ${dayLabel(p.renews)}', style: t.bodySmall),
        Text(p.source, style: t.bodySmall),
        if (p.kind == 'Health' && soon)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => NewsNotePage(note: newsNotes.firstWhere((n) => n.id == 'health')))),
              child: const Text('See what reports compare for 2027'),
            ),
          ),
      ]),
    );
  }

  List<Widget> _year(TextTheme t, List<int> worth) {
    final l = model.ledger;
    final inv = l.investedAll;
    if (invSel != 'all' && !l.investments.any((i) => i.id == invSel)) invSel = 'all';
    final invSeries = invSel == 'all' ? inv : l.investments.firstWhere((i) => i.id == invSel).year;
    final asset = assets.firstWhere((a) => a.id == assetSel);
    return [
      Section(
        sample: true,
        title: 'What you own minus what you owe',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          MonthLine(
              values: worth,
              selected: sel,
              onSelect: (i) => setState(() => sel = i),
              color: Theme.of(context).colorScheme.onSurface,
              label: 'Net worth'),
          MonthDetail(values: worth, selected: sel, what: 'worth'),
        ]),
      ),
      Section(
        title: 'Invested, past 12 months',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, children: [
            for (final (id, name) in [('all', 'All'), for (final i in l.investments) (i.id, i.name)])
              ChoiceChip(label: Text(name), selected: invSel == id, onSelected: (_) => setState(() => invSel = id)),
          ]),
          const SizedBox(height: 8),
          MonthBars(
              values: invSeries,
              selected: sel,
              onSelect: (i) => setState(() => sel = i),
              color: investedColor,
              label: 'Invested',
              months: l.months),
          MonthDetail(values: invSeries, selected: sel, what: 'invested', months: l.months, note: l.real ? '' : 'Sample figures.'),
        ]),
      ),
      Section(
        sample: true,
        title: 'One thing at a time',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Wrap(spacing: 8, children: [
            for (final a in assets)
              ChoiceChip(label: Text(a.name.split(' (').first), selected: assetSel == a.id, onSelected: (_) => setState(() => assetSel = a.id)),
          ]),
          const SizedBox(height: 8),
          MonthLine(
              values: asset.year,
              selected: sel,
              onSelect: (i) => setState(() => sel = i),
              color: Theme.of(context).colorScheme.onSurface,
              label: asset.name),
          MonthDetail(values: asset.year, selected: sel, what: 'worth'),
          if (asset.id == 'home')
            Text('Home value is shown growing about 0.5% a month, a rough yearly appreciation. It is an estimate, not a valuation.', style: t.bodySmall),
        ]),
      ),
    ];
  }
}
