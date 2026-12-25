import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fm_app/core/news_gate.dart';
import 'package:fm_app/core/tax.dart';
import 'package:fm_app/core/types.dart' show Ymd;
import 'package:fm_app/data/news.dart';
import 'package:fm_app/data/sample.dart';
import 'package:fm_app/main.dart';
import 'package:fm_app/model.dart';
import 'package:fm_app/ui/tax_page.dart';

void main() {
  group('sample data agrees with itself', () {
    test('categories add up to what the money rules read from the messages', () {
      final total = categories.fold<int>(0, (a, c) => a + c.amount);
      expect(total, 68400);
      expect(total * 100, sampleSummary().spentPaise);
      for (final c in categories) {
        expect(c.tx.fold<int>(0, (a, t) => a + t.amount), c.amount, reason: c.name);
        expect(yearly[c.id]!.length, 12, reason: c.name);
        expect(yearly[c.id]!.last, c.amount, reason: '${c.name}: December matches this month');
      }
    });

    test('invested matches the month summary', () {
      expect(investments.fold<int>(0, (a, i) => a + i.amount) * 100, sampleSummary().investedPaise);
      expect(investedAll().last, 15000);
    });

    test('owed and worth for December', () {
      expect(owedYear.last, 2573250);
      expect(owedYear.length, 12);
      expect(netWorthYear().last, 7145000 - 2573250);
    });

    test('day counting', () {
      expect(daysBetween(today, const Ymd(2026, 12, 28)), 7);
      expect(daysBetween(today, const Ymd(2027, 1, 25)), 35);
    });
  });

  group('tax from the sample', () {
    test('new regime wins by the same amount as the web version', () {
      final c = compareRegimes(sampleTaxInputs());
      expect(c.newTax, 88140);
      expect(c.oldTax, 112819);
      expect(c.lower, 'new');
      expect(c.saving, 24679);
    });
  });

  group('news', () {
    setUp(() => model.capsRupees
      ..clear()
      ..addAll({'transport': 5000, 'food': 15000}));

    test('every sample note passes the outlet rule', () {
      expect(model.visibleNews.length, newsNotes.length);
    });

    test('a note with too few outlets is not shown', () {
      final g = evaluateNews(['Mint', 'Business Standard', 'The Economic Times', 'Financial Express']);
      expect(g.ok, isFalse);
    });

    test('no note tells anyone to buy, sell or hold', () {
      final bad = RegExp(r'\b(buy|sell|hold|accumulate)\b', caseSensitive: false);
      for (final n in newsNotes) {
        final text = [n.title, n.why ?? '', ...n.touch, ...n.sector, ...n.options, ...n.steps].join(' ');
        expect(bad.hasMatch(text), isFalse, reason: n.id);
      }
    });

    test('oil note raises transport and food alerts only where there is a cap', () {
      final a = model.alerts();
      expect(a.where((x) => x.category == 'transport' && x.level == 'news'), isNotEmpty);
      expect(a.where((x) => x.category == 'transport' && x.level == 'near'), isNotEmpty); // 4,200 of 5,000
      model.setCap('food', null);
      expect(model.alerts().where((x) => x.category == 'food'), isEmpty);
    });
  });

  group('screens', () {
    setUp(() => model.capsRupees
      ..clear()
      ..addAll({'transport': 5000, 'food': 15000}));

    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const FmApp());
    }

    Future<void> tab(WidgetTester tester, int i) async {
      await tester.tap(find.byType(NavigationDestination).at(i));
      await tester.pumpAndSettle();
    }

    testWidgets('home shows a warning for transport', (tester) async {
      await open(tester);
      expect(find.text('Worth a look'), findsOneWidget);
    });

    testWidgets('spent: this month shows payments and a cap form, not the 12-month chart', (tester) async {
      await open(tester);
      await tab(tester, 1);
      expect(find.text('Spent this month'), findsOneWidget);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(find.text('Each payment in December'), findsOneWidget);
      expect(find.text('Monthly limit for food'), findsOneWidget);
      expect(find.textContaining('Tap a month to see it'), findsNothing);
    });

    testWidgets('spent: 12 months shows the total big and the average small', (tester) async {
      await open(tester);
      await tab(tester, 1);
      await tester.tap(find.text('Past 12 months'));
      await tester.pumpAndSettle();
      expect(find.text('Total spent, last 12 months'), findsOneWidget);
      expect(find.textContaining('a month, on average'), findsWidgets);
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Tap a month to see it'), findsOneWidget);
      expect(find.text('Each payment in December'), findsNothing);
    });

    testWidgets('owe: payments, loans, card use and credit score text without a score', (tester) async {
      await open(tester);
      await tab(tester, 2);
      expect(find.text('Payments due'), findsOneWidget);
      expect(find.text('What helps your credit score'), findsOneWidget);
      expect(find.textContaining('does not show or predict your score'), findsOneWidget);
      await tester.tap(find.text('Mark paid').first);
      await tester.pumpAndSettle();
      expect(find.text('Paid on time'), findsOneWidget);
    });

    testWidgets('own: insurance reminders and the health comparison link', (tester) async {
      await open(tester);
      await tab(tester, 3);
      await tester.scrollUntilVisible(find.text('Insurance'), 300, scrollable: find.byType(Scrollable).last);
      expect(find.text('Insurance'), findsOneWidget);
      expect(find.text('See what reports compare for 2027'), findsWidgets);
    });

    testWidgets('tax: both regimes and the unchecked-year warning', (tester) async {
      await open(tester);
      await tab(tester, 4);
      expect(find.text('Which regime costs less'), findsOneWidget);
      expect(find.textContaining('The new regime costs about'), findsOneWidget);
      model.setTaxYear('2024-25');
      await tester.pumpAndSettle();
      expect(find.textContaining('not yet checked'), findsOneWidget);
      model.setTaxYear('2026-27');
    });

    testWidgets('news: list and a note page', (tester) async {
      await open(tester);
      await tab(tester, 5);
      expect(find.text('When crude oil prices swing'), findsOneWidget);
      await tester.tap(find.text('When crude oil prices swing'));
      await tester.pumpAndSettle();
      expect(find.text('What it touches in your money'), findsOneWidget);
      expect(find.textContaining('Nothing here says to buy, sell or hold anything'), findsOneWidget);
    });
  });
}
