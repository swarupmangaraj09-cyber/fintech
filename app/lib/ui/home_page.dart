import 'package:flutter/material.dart';

import '../data/ledger.dart';
import '../data/sample.dart' show monthLong, monthNames;
import '../data/stored.dart';
import '../model.dart';
import 'colors.dart';
import 'data_page.dart';
import 'fix_sheet.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final l = model.ledger;
        final s = l.summary;
        final income = s.incomePaise <= 0 ? 1 : s.incomePaise;
        int flex(int v) => (v * 1000 ~/ income).clamp(0, 1000);
        final leftFlex = flex(s.leftPaise > 0 ? s.leftPaise : 0);
        final alerts = model.alerts();
        final m = l.months.last;
        return Scaffold(
          appBar: AppBar(
            title: Text('${monthLong[m.$2 - 1]} ${m.$1}'),
            actions: [
              IconButton(
                tooltip: 'Your data',
                icon: const Icon(Icons.manage_accounts_outlined),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const DataPage())),
              ),
            ],
          ),
          body: ListView(padding: const EdgeInsets.all(16), children: [
            if (model.sms == SmsState.notAsked && !model.promptHidden) _prompt(theme),
            if (model.scanning) const Padding(padding: EdgeInsets.only(bottom: 12), child: LinearProgressIndicator()),
            if (model.error != null) Padding(padding: const EdgeInsets.only(bottom: 8), child: WarnText(model.error!)),
            Section(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                MoneyLine('Income', rs(s.incomePaise ~/ 100), dot: incomeColor),
                MoneyLine('Spent', rs(s.spentPaise ~/ 100), dot: spentColor),
                MoneyLine('Invested', rs(s.investedPaise ~/ 100), dot: investedColor),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(
                    height: 18,
                    child: Row(children: [
                      if (flex(s.spentPaise) > 0) Expanded(flex: flex(s.spentPaise), child: const ColoredBox(color: spentColor)),
                      if (flex(s.investedPaise) > 0)
                        Expanded(flex: flex(s.investedPaise), child: const ColoredBox(color: investedColor)),
                      if (leftFlex > 0) Expanded(flex: leftFlex, child: const ColoredBox(color: incomeColor)),
                    ]),
                  ),
                ),
                const SizedBox(height: 4),
                Text('${s.pctSpent}% spent  ·  ${s.pctInvested}% invested  ·  ${s.pctLeft}% left', style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                BigNumber('Left after spending and investing', rs(s.leftPaise ~/ 100), color: s.overspent ? warnColor : null),
                if (l.real && s.incomePaise == 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('No income message found for this month yet, so "left" is shown as less than nothing.', style: theme.textTheme.bodySmall),
                  ),
              ]),
            ),
            if (l.needsATap.isNotEmpty) _needsATap(context, l),
            if (alerts.isNotEmpty)
              Section(
                title: 'Worth a look',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final a in alerts) WarnText('${l.categoryName(a.category)}: ${a.text}'),
                ]),
              ),
            Text(
                l.real
                    ? 'Your own figures, from ${model.bankMessages} bank messages read on this phone.'
                    : 'Sample figures. Your own appear once you allow bank messages.',
                style: theme.textTheme.bodySmall),
          ]),
        );
      },
    );
  }

  Widget _prompt(ThemeData theme) => Section(
        title: 'Use your bank messages',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(
              'The app can read your Kotak, SBI and HDFC Bank messages to fill these pages with your own money. '
              'It reads only messages from those banks, on this phone. Other messages are never read. '
              'The message text is not kept, only the date, amount and who was paid, and nothing leaves your phone.'),
          const SizedBox(height: 10),
          Row(children: [
            FilledButton(onPressed: model.allowSms, child: const Text('Allow')),
            const SizedBox(width: 8),
            TextButton(onPressed: model.hidePrompt, child: const Text('Not now')),
          ]),
        ]),
      );

  Widget _needsATap(BuildContext context, Ledger l) => Section(
        title: 'Money in that we could not sort',
        subtitle: 'Is it income, or just money moved around?',
        child: Column(children: [
          for (final StoredTxn t in l.needsATap.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(
                  child: Text('${rs((t.amountPaise + 50) ~/ 100)}${t.party.isEmpty ? '' : ' from ${t.party}'} · ${t.day.d} ${monthNames[t.day.m - 1]}'),
                ),
                TextButton(onPressed: () => model.choose(t, 'income'), child: const Text('Income')),
                TextButton(onPressed: () => model.choose(t, 'skip'), child: const Text('Not income')),
                IconButton(
                  tooltip: 'More choices',
                  icon: const Icon(Icons.more_horiz),
                  onPressed: () => showFixSheet(context, t),
                ),
              ]),
            ),
        ]),
      );
}
