// Holds the phone's rules to the same answers as the tested Python rules.
// The answers live in ../fixtures/core_cases.json (made by core/tools/make_fixtures.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fm_app/core/caps.dart';
import 'package:fm_app/core/categorise.dart';
import 'package:fm_app/core/news_gate.dart';
import 'package:fm_app/core/sms.dart';
import 'package:fm_app/core/summary.dart';
import 'package:fm_app/core/tax.dart';
import 'package:fm_app/core/types.dart';

Map<String, dynamic> _load() =>
    jsonDecode(File('../fixtures/core_cases.json').readAsStringSync()) as Map<String, dynamic>;

List<Classified> _classifyAll(List<dynamic> messages, Ymd received) => [
      for (final m in messages)
        if (parseSms(m as String, received: received) case final t?) classify(t),
    ];

void main() {
  final fx = _load();

  group('reading messages', () {
    for (final c in fx['sms'] as List) {
      final text = c['text'] as String;
      test('"${text.length > 60 ? text.substring(0, 60) : text}"', () {
        final t = parseSms(text, received: Ymd.parse(c['received'] as String));
        final e = c['expect'] as Map<String, dynamic>?;
        if (e == null) {
          expect(t, isNull);
          return;
        }
        expect(t, isNotNull);
        final k = classify(t!);
        expect(t.day.iso(), e['day']);
        expect(t.amountPaise, e['amountPaise']);
        expect(t.direction, e['direction']);
        expect(t.source, e['source']);
        expect(t.party, e['party']);
        expect(t.account, e['account']);
        expect(k.kind, e['kind']);
        expect(k.category, e['category']);
        expect(k.why, e['why']);
      });
    }
  });

  group('month summary', () {
    for (final c in fx['summary'] as List) {
      test(c['name'] as String, () {
        final items = _classifyAll(c['messages'] as List, Ymd.parse(c['received'] as String));
        final s = monthSummary(items, c['year'] as int, c['month'] as int,
            incomeOverridePaise: c['incomeOverridePaise'] as int?);
        final e = c['expect'] as Map<String, dynamic>;
        expect(s.incomePaise, e['incomePaise']);
        expect(s.spentPaise, e['spentPaise']);
        expect(s.investedPaise, e['investedPaise']);
        expect(s.leftPaise, e['leftPaise']);
        expect(s.overspent, e['overspent']);
        expect(s.spentByCategory, Map<String, int>.from(e['spentByCategory'] as Map));
        expect(s.investedByKind, Map<String, int>.from(e['investedByKind'] as Map));
        expect(s.pctSpent, e['pctSpent']);
        expect(s.pctInvested, e['pctInvested']);
        expect(s.pctLeft, e['pctLeft']);
        expect(s.needsATap.length, e['needsATap']);
      });
    }
  });

  group('cap alerts', () {
    var n = 0;
    for (final c in fx['caps'] as List) {
      test('case ${++n}', () {
        final news = <String, List<String>>{
          for (final en in (c['news'] as Map).entries) en.key as String: List<String>.from(en.value as List),
        };
        final a = capAlerts(Map<String, int>.from(c['spentPaise'] as Map), Map<String, int>.from(c['capsPaise'] as Map), news);
        final got = [for (final x in a) '${x.category}:${x.level}'];
        final want = [for (final x in c['expect'] as List) '${x['category']}:${x['level']}'];
        expect(got, want);
      });
    }
  });

  group('tax by regime', () {
    for (final c in (fx['regimes'] as Map)['new'] as List) {
      test('new regime ${c['year']} taxable ${c['taxable']}', () {
        expect(newRegimeTax(c['taxable'] as int, c['year'] as String), c['tax']);
      });
    }
    for (final c in (fx['regimes'] as Map)['old'] as List) {
      test('old regime taxable ${c['taxable']}', () {
        expect(oldRegimeTax(c['taxable'] as int), c['tax']);
      });
    }
  });

  group('tax comparison', () {
    var n = 0;
    for (final c in fx['tax'] as List) {
      test('case ${++n} (${c['year']})', () {
        final inp = TaxInputs.fromJson(Map<String, dynamic>.from(c['inputs'] as Map));
        final r = compareRegimes(inp, c['year'] as String);
        final e = c['expect'] as Map<String, dynamic>;
        expect(r.verified, e['verified']);
        expect(r.law, e['law']);
        expect(r.lower, e['lower']);
        expect(r.saving, e['saving']);
        expect(r.oldNeedsDeductionsOf, e['oldNeedsDeductionsOf']);
        expect(r.newTaxable, e['newTaxable']);
        expect(r.newTax, e['newTax']);
        expect(r.oldTaxable, e['oldTaxable']);
        expect(r.oldTax, e['oldTax']);
        expect(r.deductions, Map<String, int>.from(e['deductions'] as Map));
        final rooms = roomLeft(inp);
        final want = e['roomLeft'] as List;
        expect(rooms.length, want.length);
        for (var i = 0; i < rooms.length; i++) {
          expect(rooms[i].section, want[i]['section']);
          expect(rooms[i].room, want[i]['room']);
          expect(rooms[i].oldRegimeTaxSaved, want[i]['old_regime_tax_saved']);
        }
      });
    }
  });

  group('news rule', () {
    var n = 0;
    for (final c in fx['news'] as List) {
      test('case ${++n}', () {
        final g = evaluateNews(List<String>.from(c['outlets'] as List), internationalEvent: c['international'] as bool);
        final e = c['expect'] as Map<String, dynamic>;
        expect(g.ok, e['ok']);
        expect(g.indian, e['indian']);
        expect(g.international, e['international']);
        expect(g.reason, e['reason']);
      });
    }
  });

  group('rupee formatting', () {
    test('Indian grouping', () {
      expect(
        [0, 99900, 100000, 12000000, 123456700, -250000].map(formatInr).toList(),
        ['₹0', '₹999', '₹1,000', '₹1,20,000', '₹12,34,567', '-₹2,500'],
      );
    });
  });
}
