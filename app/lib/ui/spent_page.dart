import 'package:flutter/material.dart';

import '../data/sample.dart';
import '../data/ledger.dart' show LeftOut;
import '../model.dart';
import 'colors.dart';
import 'fix_sheet.dart';
import 'widgets.dart';

class SpentPage extends StatefulWidget {
  const SpentPage({super.key});

  @override
  State<SpentPage> createState() => _SpentPageState();
}

class _SpentPageState extends State<SpentPage> {
  bool year = false;
  String? open;
  int sel = 11;

  int total(CatData c) => (model.ledger.yearly[c.id] ?? [c.amount]).fold<int>(0, (a, b) => a + b);

  @override
  Widget build(BuildContext context) {
    final l = model.ledger;
    final cats = [...l.categories];
    if (year) cats.sort((a, b) => total(b).compareTo(total(a)));
    final monthTotal = l.categories.fold<int>(0, (a, c) => a + c.amount);
    final yearTotal = l.categories.fold<int>(0, (a, c) => a + total(c));
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Where it went')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) => ListView(padding: const EdgeInsets.all(16), children: [
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('This month')),
              ButtonSegment(value: true, label: Text('Past 12 months')),
            ],
            selected: {year},
            onSelectionChanged: (s) => setState(() {
              year = s.first;
              open = null;
            }),
          ),
          const SizedBox(height: 12),
          Section(
            child: year
                ? BigNumber('Total spent, last 12 months', rs(yearTotal), small: '${rs(yearTotal ~/ 12)} a month, on average')
                : BigNumber('Spent this month', rs(monthTotal), small: 'Money you invest is not spending. See the Own tab.'),
          ),
          if (cats.isEmpty) const Text('No spending found yet.'),
          for (final c in cats) _row(c, t),
          if (!year && l.leftOut.isNotEmpty) _leftOut(l.leftOut, t),
        ]),
      ),
    );
  }

  Widget _leftOut(List<LeftOut> items, TextTheme t) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: ExpansionTile(
          title: Text('Left out of spending (${items.length})'),
          subtitle: const Text('Card bill payments, refunds and money moved between your own accounts'),
          children: [
            for (final x in items)
              ListTile(
                dense: true,
                title: Text('${rs((x.txn.amountPaise + 50) ~/ 100)} · ${x.txn.party.isEmpty ? 'Payment' : x.txn.party}'),
                subtitle: Text('${x.txn.day.d} ${monthNames[x.txn.day.m - 1]} · ${x.reason}'),
                onTap: () => showFixSheet(context, x.txn),
              ),
          ],
        ),
      );

  Widget _row(CatData c, TextTheme t) {
    final isOpen = open == c.id;
    final l = model.ledger;
    final series = l.yearly[c.id] ?? List<int>.filled(12, 0);
    final avg = total(c) ~/ 12;
    final cap = model.capsRupees[c.id];
    final alerts = [for (final a in model.alerts()) if (a.category == c.id) a];
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        InkWell(
          onTap: () => setState(() => open = isOpen ? null : c.id),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(width: 10, height: 10, decoration: const BoxDecoration(color: spentColor, shape: BoxShape.circle)),
                const SizedBox(width: 8),
                Expanded(child: Text(c.name, style: t.titleSmall)),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text(year ? rs(total(c)) : rs(c.amount),
                      style: year ? t.titleMedium?.copyWith(fontWeight: FontWeight.w700) : t.titleSmall),
                  if (year) Text('${rs(avg)} a month, on average', style: t.bodySmall),
                ]),
              ]),
              for (final a in alerts) WarnText(a.text),
            ]),
          ),
        ),
        if (isOpen)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Divider(),
              if (year) ...[
                MonthBars(
                    values: series,
                    selected: sel,
                    onSelect: (i) => setState(() => sel = i),
                    color: spentColor,
                    label: 'Spending on ${c.name}',
                    months: l.months),
                MonthDetail(values: series, selected: sel, what: 'spent', months: l.months, note: l.real ? '' : 'Sample figures.'),
              ] else ...[
                Text('Each payment in ${monthNames[l.months.last.$2 - 1]}${l.real ? '. Tap one to change where it belongs.' : ''}', style: t.bodySmall),
                for (final x in c.tx)
                  InkWell(
                    onTap: x.id == null || l.byId[x.id] == null ? null : () => showFixSheet(context, l.byId[x.id]!),
                    child: MoneyLine('${x.when}  ${x.what}', rs(x.amount)),
                  ),
              ],
              const SizedBox(height: 8),
              if (c.id == 'loans')
                Text('EMIs are fixed, so no cap is needed. To see how much of each loan is left, open the Owe tab.',
                    style: t.bodySmall)
              else
                _CapEditor(key: ValueKey('cap-${c.id}'), cat: c, cap: cap, avg: avg, high: series.reduce((a, b) => a > b ? a : b)),
            ]),
          ),
      ]),
    );
  }
}

class _CapEditor extends StatefulWidget {
  final CatData cat;
  final int? cap;
  final int avg, high;
  const _CapEditor({super.key, required this.cat, required this.cap, required this.avg, required this.high});

  @override
  State<_CapEditor> createState() => _CapEditorState();
}

class _CapEditorState extends State<_CapEditor> {
  late final TextEditingController ctl = TextEditingController(text: widget.cap?.toString() ?? '');

  @override
  void dispose() {
    ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Monthly limit for ${widget.cat.name.toLowerCase()}', style: t.titleSmall),
      Text('A usual month is ${rs(widget.avg)}. The highest was ${rs(widget.high)}. You are told at 80% and when you pass it.',
          style: t.bodySmall),
      const SizedBox(height: 6),
      Row(children: [
        Expanded(
          child: TextField(
            controller: ctl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(prefixText: '₹ ', hintText: 'No limit set', isDense: true, border: OutlineInputBorder()),
          ),
        ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => model.setCap(widget.cat.id, int.tryParse(ctl.text.replaceAll(',', '').trim())),
          child: const Text('Save'),
        ),
      ]),
    ]);
  }
}
