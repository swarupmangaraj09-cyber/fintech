import 'package:flutter/material.dart';

import 'core/categorise.dart';
import 'core/caps.dart' show formatInr;
import 'core/sms.dart';
import 'core/summary.dart';
import 'core/types.dart';

// The three money colours are used everywhere, and only for what they mean.
const incomeColor = Color(0xFF1F9D55); // green
const spentColor = Color(0xFFF08A24); // orange
const investedColor = Color(0xFFE8B923); // yellow
const warnColor = Color(0xFFB3261E); // deep red

void main() => runApp(const FmApp());

class FmApp extends StatelessWidget {
  const FmApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Finance Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: incomeColor),
        darkTheme: ThemeData(useMaterial3: true, colorSchemeSeed: incomeColor, brightness: Brightness.dark),
        home: const HomePage(),
      );
}

/// Sample messages, so the screen shows something before the person allows SMS or email.
const _sample = [
  'INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY.',
  'Rs 32,500 debited from a/c XX1234 on 05-12-26 towards HOME LOAN EMI.',
  'Rs 6,800 debited from a/c XX1234 on 05-12-26 towards PERSONAL LOAN EMI.',
  'Rs 10,000 debited from a/c XX1234 on 05-12-26 to ZERODHA COIN SIP.',
  'Rs 2,500 debited from a/c XX1234 on 06-12-26 for PPF deposit.',
  'Rs 2,500 debited from a/c XX1234 on 06-12-26 to NPS Protean.',
  'Rs 9,800 spent on HDFC Bank Card XX9876 at RESTAURANT on 02-12-2026.',
  'Rs 5,100 spent on HDFC Bank Card XX9876 at AMAZON on 08-12-2026.',
  'Rs 4,800 debited from a/c XX1234 on 11-12-26 to BESCOM electricity.',
  'Rs 4,200 debited from a/c XX1234 on 12-12-26 to UBER INDIA.',
  'Rs 2,700 debited from a/c XX1234 on 15-12-26 to RAVI KUMAR.',
  'Rs 2,500 debited from a/c XX1234 on 13-12-26 to APOLLO PHARMACY.',
];

MonthSummary sampleSummary() {
  const received = Ymd(2026, 12, 21);
  final items = [
    for (final m in _sample)
      if (parseSms(m, received: received) case final t?) classify(t),
  ];
  return monthSummary(items, 2026, 12);
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = sampleSummary();
    final theme = Theme.of(context);
    Widget line(Color c, String label, int paise) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: c, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(child: Text(label, style: theme.textTheme.bodyMedium)),
            Text(formatInr(paise), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ]),
        );
    final income = s.incomePaise <= 0 ? 1 : s.incomePaise;
    int flex(int v) => (v * 1000 ~/ income).clamp(0, 1000);
    final leftFlex = flex(s.leftPaise > 0 ? s.leftPaise : 0);
    return Scaffold(
      appBar: AppBar(title: const Text('December 2026')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              line(incomeColor, 'Income', s.incomePaise),
              line(spentColor, 'Spent', s.spentPaise),
              line(investedColor, 'Invested', s.investedPaise),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 18,
                  child: Row(children: [
                    if (flex(s.spentPaise) > 0) Expanded(flex: flex(s.spentPaise), child: const ColoredBox(color: spentColor)),
                    if (flex(s.investedPaise) > 0) Expanded(flex: flex(s.investedPaise), child: const ColoredBox(color: investedColor)),
                    if (leftFlex > 0) Expanded(flex: leftFlex, child: const ColoredBox(color: incomeColor)),
                  ]),
                ),
              ),
              const SizedBox(height: 4),
              Text('${s.pctSpent}% spent  ·  ${s.pctInvested}% invested  ·  ${s.pctLeft}% left',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              Text('Left after spending and investing', style: theme.textTheme.bodySmall),
              Text(formatInr(s.leftPaise),
                  style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w700, color: s.overspent ? warnColor : null)),
            ]),
          ),
        ),
        const SizedBox(height: 8),
        Text('Sample figures. Your own appear once you allow bank messages.', style: theme.textTheme.bodySmall),
      ]),
    );
  }
}
