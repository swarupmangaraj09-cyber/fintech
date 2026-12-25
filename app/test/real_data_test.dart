import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fm_app/core/senders.dart';
import 'package:fm_app/core/types.dart';
import 'package:fm_app/data/importer.dart';
import 'package:fm_app/data/ledger.dart';
import 'package:fm_app/data/stored.dart';
import 'package:fm_app/main.dart';
import 'package:fm_app/model.dart';
import 'package:fm_app/platform/sms_inbox.dart';

int ms(int y, int m, int d) => DateTime(y, m, d, 10).millisecondsSinceEpoch;

final inbox = <RawSms>[
  RawSms(1, 'JD-KOTAKB-S', 'INR 1,20,000.00 credited to a/c XX1234 on 01-12-2026 by ACME SALARY.', ms(2026, 12, 1)),
  RawSms(2, 'VM-HDFCBK-T', 'Rs 32,500 debited from a/c XX1234 on 05-12-26 towards HOME LOAN EMI.', ms(2026, 12, 5)),
  RawSms(3, 'AX-CBSBI-S', 'Rs 10,000 debited from a/c XX1234 on 05-12-26 to ZERODHA COIN SIP.', ms(2026, 12, 5)),
  RawSms(4, 'AD-SBIPSG-T', 'Rs 1,250.00 debited from a/c XX1234 on 21-12-26 to SWIGGY.', ms(2026, 12, 21)),
  RawSms(5, 'KOTAKB', 'Rs 2,500 debited from a/c XX1234 on 13-12-26 to APOLLO PHARMACY.', ms(2026, 12, 13)),
  RawSms(6, 'AX-HDFCBK-P', 'Pre-approved loan of Rs 5,00,000 for you! Offer ends soon.', ms(2026, 12, 14)),
  RawSms(7, 'AMAZON', 'Rs 999 debited from a/c XX1234 on 14-12-26 to SOMEONE.', ms(2026, 12, 14)),
  RawSms(8, 'VM-HDFCBK-S', '123456 is your OTP for Rs 500 payment. Do not share.', ms(2026, 12, 15)),
  RawSms(9, 'JD-HDFCBK-S', 'Your credit card bill of Rs 18,250 is due on 28-12-2026.', ms(2026, 12, 16)),
  RawSms(10, 'VM-HDFCBK-T', 'Rs 900 debited from a/c XX1234 on 10-11-26 to BIGBASKET.', ms(2026, 11, 10)),
];

class FakeInbox implements SmsInbox {
  FakeInbox({this.allow = true, this.hasPermission = false});
  bool allow, hasPermission;
  List<String>? lastHeaders;
  @override
  Future<bool> get supported async => true;
  @override
  Future<bool> granted() async => hasPermission;
  @override
  Future<bool> request() async => hasPermission = allow;
  @override
  Future<List<RawSms>> read({required List<String> headers, required int sinceMs}) async {
    lastHeaders = headers;
    return inbox; // includes senders that must be ignored, to prove they are
  }

  @override
  Future<String?> filesDir() async => null;
}

void main() {
  group('senders', () {
    test('every sender the person listed is read', () {
      const listed = {
        'JD-KOTAKB-S': 'KOTAKB', 'VK-KOTAKB-S': 'KOTAKB', 'JX-KOTAKB-S': 'KOTAKB', 'AD-KOTAKB-S': 'KOTAKB',
        'AX-CBSBI-S': 'CBSBI', 'AD-SBIPSG-T': 'SBIPSG', 'VM-HDFCBK-T': 'HDFCBK', 'JD-HDFCBK-S': 'HDFCBK',
        'VM-HDFCBK-S': 'HDFCBK', 'KOTAKB': 'KOTAKB', 'HDFCBK': 'HDFCBK', 'CBSBI': 'CBSBI',
      };
      listed.forEach((sender, header) => expect(bankHeader(sender), header, reason: sender));
    });

    test('lower case and spaces do not matter', () {
      expect(bankHeader(' vm-hdfcbk-t '), 'HDFCBK');
    });

    test('other senders are not read', () {
      for (final s in [
        'AX-HDFCBK-P', // promotional
        'JD-KOTAKB-G', // government
        'AMAZON', 'VM-SWIGGY-S', '+919812345678', 'JD-HDFCBKX-S', 'HDFCBK-S-X', 'XX-YY-HDFCBK-S', '', 'HDFC',
      ]) {
        expect(bankHeader(s), isNull, reason: s);
      }
    });
  });

  group('reading messages', () {
    test('only bank messages count, and each is sorted', () {
      final r = scanMessages(inbox);
      expect(r.bankMessages, 8); // not the promo, not AMAZON
      expect(r.txns.map((t) => t.id).toSet(), {'sms:1', 'sms:2', 'sms:3', 'sms:4', 'sms:5', 'sms:10'});
      final byId = {for (final t in r.txns) t.id: t};
      expect(byId['sms:1']!.kind, 'income');
      expect(byId['sms:2']!.category, 'loans');
      expect(byId['sms:3']!.kind, 'invested');
      expect(byId['sms:4']!.category, 'food');
      expect(byId['sms:4']!.amountPaise, 125000);
      expect(byId['sms:5']!.category, 'health');
    });

    test('an OTP is not listed, a bill due is', () {
      final r = scanMessages(inbox);
      expect(r.skipped.length, 1);
      expect(r.skipped.single.masked, contains('18,250'));
    });

    test('the same message twice counts once', () {
      final r = scanMessages([inbox[3], inbox[3]]);
      expect(r.txns.length, 1);
    });

    test('masking hides long numbers and UPI ids but keeps amounts', () {
      expect(maskForSharing('Rs 100 sent to ravi@oksbi from a/c 123456789 ref 12'),
          'Rs 100 sent to xxx@xxx from a/c XXXXXXXXX ref 12');
    });
  });

  group('what is kept on the phone', () {
    test('no message text is saved', () {
      final data = LedgerData(txns: scanMessages(inbox).txns);
      final text = data.encode();
      expect(text, isNot(contains('debited')));
      expect(text, isNot(contains('XX1234')));
      expect(text, isNot(contains('OTP')));
    });

    test('saved and loaded back the same', () {
      final data = LedgerData(txns: scanMessages(inbox).txns, choices: {'party:swiggy': 'spent:shop'}, caps: {'food': 9000}, smsAsked: true)
        ..lastBankMessages = 8;
      final back = LedgerData.decode(data.encode());
      expect(back.txns.length, data.txns.length);
      expect(back.txns.first.toJson(), data.txns.first.toJson());
      expect(back.choices, {'party:swiggy': 'spent:shop'});
      expect(back.caps, {'food': 9000});
      expect(back.smsAsked, isTrue);
      expect(back.lastBankMessages, 8);
    });

    test('a damaged file gives an empty ledger, not a crash', () {
      expect(LedgerData.decode('{not json').txns, isEmpty);
      expect(LedgerData.decode('{"txns":[{"id":1}]}').txns, isEmpty);
    });

    test('a file in a folder', () async {
      final dir = await Directory.systemTemp.createTemp('fm_test');
      addTearDown(() => dir.delete(recursive: true));
      final store = FileLedgerStore(dir.path);
      expect((await store.load()).txns, isEmpty);
      await store.save(LedgerData(txns: scanMessages(inbox).txns));
      expect((await store.load()).txns.length, 6);
      await store.clear();
      expect((await store.load()).txns, isEmpty);
    });
  });

  group('the ledger from real payments', () {
    final txns = scanMessages(inbox).txns;
    final l = Ledger.fromStored(txns, const {}, const Ymd(2026, 12, 25));

    test('this month adds up', () {
      expect(l.real, isTrue);
      expect(l.summary.incomePaise, 12000000);
      expect(l.summary.spentPaise, 3250000 + 125000 + 250000);
      expect(l.summary.investedPaise, 1000000);
      expect(l.summary.leftPaise, 12000000 - 3625000 - 1000000);
    });

    test('twelve months, oldest first', () {
      expect(l.months.first, (2026, 1));
      expect(l.months.last, (2026, 12));
      expect(Ledger.last12(const Ymd(2027, 1, 15)).first, (2026, 2));
      expect(Ledger.last12(const Ymd(2027, 1, 15)).last, (2027, 1));
    });

    test('the twelve-month figures use the right months', () {
      expect(l.yearly['food']![10], 900); // November
      expect(l.yearly['food']![11], 1250); // December
      expect(l.investments.single.id, 'sip');
      expect(l.investments.single.year[11], 10000);
    });

    test('categories are the ones with spending, biggest first', () {
      expect(l.categories.map((c) => c.id), ['loans', 'health', 'food']);
      expect(l.categories.last.tx.single.what, 'SWIGGY');
    });

    test('the person\'s choice moves a payment, and only for that payee', () {
      final swiggy = txns.firstWhere((t) => t.id == 'sms:4');
      final moved = Ledger.fromStored(txns, {choiceKey(swiggy): 'spent:shop'}, const Ymd(2026, 12, 25));
      expect(moved.summary.spentByCategory['shop'], 125000);
      expect(moved.summary.spentByCategory['food'], isNull);
      expect(moved.summary.spentPaise, l.summary.spentPaise);
    });

    test('a choice that does not fit is ignored', () {
      final salary = txns.firstWhere((t) => t.id == 'sms:1');
      expect(applyChoice(salary, 'spent:food').kind, 'income'); // money in cannot be spending
      final swiggy = txns.firstWhere((t) => t.id == 'sms:4');
      expect(applyChoice(swiggy, 'income').kind, 'spent'); // money out cannot be income
      expect(applyChoice(swiggy, 'spent:nonsense').category, 'food');
    });

    test('"not counted" removes a payment from spending and lists it', () {
      final swiggy = txns.firstWhere((t) => t.id == 'sms:4');
      final skipped = Ledger.fromStored(txns, {choiceKey(swiggy): 'skip'}, const Ymd(2026, 12, 25));
      expect(skipped.summary.spentPaise, l.summary.spentPaise - 125000);
      expect(skipped.leftOut.single.txn.id, 'sms:4');
    });
  });

  group('the app model', () {
    test('asks first, then reads only bank senders', () async {
      final fake = FakeInbox();
      model = AppModel(inbox: fake, store: MemoryLedgerStore(), clock: () => const Ymd(2026, 12, 25));
      await model.init();
      expect(model.sms, SmsState.notAsked);
      expect(model.ledger.real, isFalse); // still sample figures

      await model.allowSms();
      expect(model.sms, SmsState.granted);
      expect(fake.lastHeaders!.toSet(), bankHeaders);
      expect(model.ledger.real, isTrue);
      expect(model.bankMessages, 8);
      expect(model.capsRupees, isEmpty); // the sample limits are gone
    });

    test('saying no keeps sample figures', () async {
      model = AppModel(inbox: FakeInbox(allow: false), store: MemoryLedgerStore(), clock: () => const Ymd(2026, 12, 25));
      await model.init();
      await model.allowSms();
      expect(model.sms, SmsState.denied);
      expect(model.ledger.real, isFalse);
    });

    test('figures and choices survive a restart', () async {
      final store = MemoryLedgerStore();
      model = AppModel(inbox: FakeInbox(), store: store, clock: () => const Ymd(2026, 12, 25));
      await model.init();
      await model.allowSms();
      model.choose(model.ledger.byId['sms:4']!, 'spent:shop');
      model.setCap('shop', 3000);
      await Future<void>.delayed(Duration.zero);

      model = AppModel(inbox: FakeInbox(hasPermission: false), store: store, clock: () => const Ymd(2026, 12, 25));
      await model.init();
      expect(model.sms, SmsState.denied); // asked before, then not granted
      expect(model.ledger.real, isTrue);
      expect(model.ledger.summary.spentByCategory['shop'], 125000);
      expect(model.capsRupees, {'shop': 3000});
    });

    test('deleting goes back to sample figures', () async {
      final store = MemoryLedgerStore();
      model = AppModel(inbox: FakeInbox(), store: store, clock: () => const Ymd(2026, 12, 25));
      await model.init();
      await model.allowSms();
      await model.deleteEverything();
      expect(model.ledger.real, isFalse);
      expect((await store.load()).txns, isEmpty);
    });
  });

  group('screens with real data', () {
    Future<void> open(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 3200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      model = AppModel(inbox: FakeInbox(), store: MemoryLedgerStore(), clock: () => const Ymd(2026, 12, 25));
      await model.init();
      await tester.pumpWidget(const FmApp());
    }

    testWidgets('home asks, then shows the person\'s own figures', (tester) async {
      await open(tester);
      expect(find.text('Use your bank messages'), findsOneWidget);
      expect(find.textContaining('Sample figures. Your own appear'), findsOneWidget);
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      expect(find.text('Use your bank messages'), findsNothing);
      expect(find.text('Your own figures, from 8 bank messages read on this phone.'), findsOneWidget);
      expect(find.text('₹1,20,000'), findsOneWidget);
    });

    testWidgets('owe says it is still sample once the rest is real', (tester) async {
      await open(tester);
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(NavigationDestination).at(2));
      await tester.pumpAndSettle();
      expect(find.textContaining('still shows sample figures'), findsOneWidget);
    });

    testWidgets('a payment can be moved to another category from Spent', (tester) async {
      await open(tester);
      await tester.tap(find.text('Allow'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('SWIGGY'));
      await tester.pumpAndSettle();
      expect(find.text('This applies to every payment to SWIGGY, now and later.'), findsOneWidget);
      await tester.tap(find.text('Spending: Shopping'));
      await tester.pumpAndSettle();
      expect(model.ledger.summary.spentByCategory['shop'], 125000);
    });
  });
}
