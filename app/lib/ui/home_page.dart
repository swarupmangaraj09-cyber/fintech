import 'package:flutter/material.dart';

import '../data/sample.dart';
import '../model.dart';
import 'colors.dart';
import 'widgets.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = sampleSummary();
    final theme = Theme.of(context);
    final income = s.incomePaise <= 0 ? 1 : s.incomePaise;
    int flex(int v) => (v * 1000 ~/ income).clamp(0, 1000);
    final leftFlex = flex(s.leftPaise > 0 ? s.leftPaise : 0);
    return Scaffold(
      appBar: AppBar(title: const Text('December 2026')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final alerts = model.alerts();
          return ListView(padding: const EdgeInsets.all(16), children: [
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
                      if (flex(s.spentPaise) > 0)
                        Expanded(flex: flex(s.spentPaise), child: const ColoredBox(color: spentColor)),
                      if (flex(s.investedPaise) > 0)
                        Expanded(flex: flex(s.investedPaise), child: const ColoredBox(color: investedColor)),
                      if (leftFlex > 0) Expanded(flex: leftFlex, child: const ColoredBox(color: incomeColor)),
                    ]),
                  ),
                ),
                const SizedBox(height: 4),
                Text('${s.pctSpent}% spent  ·  ${s.pctInvested}% invested  ·  ${s.pctLeft}% left',
                    style: theme.textTheme.bodySmall),
                const SizedBox(height: 16),
                BigNumber('Left after spending and investing', rs(s.leftPaise ~/ 100),
                    color: s.overspent ? warnColor : null),
              ]),
            ),
            if (alerts.isNotEmpty)
              Section(
                title: 'Worth a look',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final a in alerts)
                    WarnText('${categories.firstWhere((c) => c.id == a.category).name}: ${a.text}'),
                ]),
              ),
            Text('Sample figures. Your own appear once you allow bank messages.', style: theme.textTheme.bodySmall),
          ]);
        },
      ),
    );
  }
}
