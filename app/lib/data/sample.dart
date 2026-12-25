// Sample figures, the same ones as the web prototype, so every screen shows something
// before the person allows bank messages or email. All money here is whole rupees.
import 'dart:math' as math;

import '../core/categorise.dart';
import '../core/sms.dart';
import '../core/summary.dart';
import '../core/types.dart';

const today = Ymd(2026, 12, 21);
const incomeMonthly = 120000;
/// Jan to Dec 2026, the twelve months the sample figures cover.
const sampleMonths = <(int, int)>[
  (2026, 1), (2026, 2), (2026, 3), (2026, 4), (2026, 5), (2026, 6),
  (2026, 7), (2026, 8), (2026, 9), (2026, 10), (2026, 11), (2026, 12),
];

const monthLong = [
  'January', 'February', 'March', 'April', 'May', 'June',
  'July', 'August', 'September', 'October', 'November', 'December'
];

const monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

class Tx {
  final String when, what;
  final int amount;
  final String? id; // set for real payments, so the person can change their category
  const Tx(this.when, this.what, this.amount, {this.id});
}

class CatData {
  final String id, name;
  final int amount;
  final List<Tx> tx;
  const CatData(this.id, this.name, this.amount, this.tx);
}

const categories = [
  CatData('loans', 'Loans and EMIs', 39300, [Tx('5 Dec', 'Home loan EMI', 32500), Tx('5 Dec', 'Personal loan EMI', 6800)]),
  CatData('food', 'Food', 9800, [
    Tx('19 Dec', 'Grocery store', 2150), Tx('14 Dec', 'Food delivery', 640),
    Tx('9 Dec', 'Supermarket', 3420), Tx('2 Dec', 'Restaurant', 3590)
  ]),
  CatData('shop', 'Shopping', 5100, [Tx('16 Dec', 'Online order', 3200), Tx('7 Dec', 'Clothes', 1900)]),
  CatData('bills', 'Bills', 4800, [
    Tx('12 Dec', 'Electricity', 1850), Tx('10 Dec', 'Mobile and internet', 1450), Tx('3 Dec', 'Water and gas', 1500)
  ]),
  CatData('transport', 'Transport', 4200, [
    Tx('18 Dec', 'Fuel', 1800), Tx('11 Dec', 'Cab rides', 1250), Tx('4 Dec', 'Metro card', 1150)
  ]),
  CatData('other', 'Other', 2700, [Tx('15 Dec', 'Gift', 1500), Tx('6 Dec', 'Subscription', 1200)]),
  CatData('health', 'Health', 2500, [Tx('13 Dec', 'Pharmacy', 1100), Tx('8 Dec', 'Doctor visit', 1400)]),
];

/// Twelve months, January to December 2026.
const yearly = <String, List<int>>{
  'loans': [39300, 39300, 39300, 39300, 39300, 39300, 39300, 39300, 39300, 39300, 39300, 39300],
  'food': [9200, 9500, 10100, 9000, 9600, 10400, 9300, 9700, 10200, 9400, 10800, 9800],
  'transport': [3800, 4100, 3900, 4400, 4600, 4200, 3700, 4000, 4300, 4500, 4700, 4200],
  'shop': [6200, 4800, 5400, 5000, 7600, 4500, 5200, 6800, 5100, 5600, 9300, 5100],
  'bills': [4600, 4700, 4500, 4800, 5300, 5400, 5100, 4900, 4600, 4700, 4800, 4800],
  'health': [1200, 3400, 1800, 900, 2200, 1500, 4100, 1300, 1700, 2000, 1600, 2500],
  'other': [2100, 3300, 2400, 2800, 1900, 2500, 3600, 2200, 2600, 3000, 2900, 2700],
};

class Invest {
  final String id, name;
  final int amount;
  final List<int> year;
  const Invest(this.id, this.name, this.amount, this.year);
}

const investments = [
  Invest('sip', 'Mutual fund SIP', 10000, [7000, 7000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000, 10000]),
  Invest('ppf', 'PPF', 2500, [2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500]),
  Invest('nps', 'NPS', 2500, [2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500, 2500]),
];

List<int> investedAll() => [for (var i = 0; i < 12; i++) investments.fold<int>(0, (a, v) => a + v.year[i])];

// ---- what is owed ----
const cardBill = [21000, 16400, 19800, 17200, 22500, 15900, 18700, 20300, 17600, 19100, 21800, 18250];
final homeBal = [for (var i = 0; i < 12; i++) 2410000 + (11 - i) * 15500];
final plBal = [for (var i = 0; i < 12; i++) 145000 + (11 - i) * 5350];
final owedYear = [for (var i = 0; i < 12; i++) homeBal[i] + plBal[i] + cardBill[i]];
const cardLimit = 300000;

class Loan {
  final String name, note;
  final int balance, emi;
  const Loan(this.name, this.balance, this.emi, this.note);
}

const loans = [
  Loan('Home loan', 2410000, 32500, 'Floating rate'),
  Loan('Personal loan', 145000, 6800, 'Check if fixed or floating'),
];

class Payment {
  final String id, name;
  final int amount;
  final Ymd due;
  const Payment(this.id, this.name, this.amount, this.due);
}

const payments = [
  Payment('card', 'Credit card bill', 18250, Ymd(2026, 12, 28)),
  Payment('home', 'Home loan EMI', 32500, Ymd(2027, 1, 5)),
  Payment('pl', 'Personal loan EMI', 6800, Ymd(2027, 1, 5)),
];

// ---- what is owned ----
int _round(num x) => (x + 0.5).floor();

class Asset {
  final String id, name;
  final int amount;
  final List<int> year;
  const Asset(this.id, this.name, this.amount, this.year);
}

final assets = <Asset>[
  Asset('home', 'Housing value', 6000000, [for (var i = 0; i < 12; i++) _round(6000000 / math.pow(1.005, 11 - i))]),
  const Asset('bank', 'Emergency fund (bank savings)', 325000,
      [265000, 278000, 251000, 296000, 312000, 287000, 301000, 318000, 294000, 309000, 336000, 325000]),
  Asset('epf', 'EPF', 420000, [for (var i = 0; i < 12; i++) 420000 - (11 - i) * 14400]),
  const Asset('mf', 'Mutual funds', 300000,
      [182000, 191000, 196000, 205000, 214000, 213000, 226000, 238000, 243000, 256000, 281000, 300000]),
  Asset('fd', 'Fixed deposit', 100000, [for (var i = 0; i < 12; i++) _round(100000 - (11 - i) * 700)]),
];

/// What you own minus what you owe, each month.
List<int> netWorthYear() => [
      for (var i = 0; i < 12; i++) assets.fold<int>(0, (a, s) => a + s.year[i]) - owedYear[i],
    ];

class Policy {
  final String kind, name, source;
  final String? who;
  final int cover, premium;
  final Ymd renews;
  const Policy(this.kind, this.name, this.cover, this.premium, this.renews, this.source, [this.who]);
}

const policies = [
  Policy('Health', 'Family floater', 1000000, 24500, Ymd(2027, 1, 25), 'Found from SMS', 'self'),
  Policy('Term', 'Term life', 10000000, 14200, Ymd(2027, 3, 12), 'Found from email'),
  Policy('Health', 'Parents’ policy', 500000, 31800, Ymd(2027, 4, 9), 'Added by you', 'parents'),
  Policy('Car', 'Family car', 600000, 14800, Ymd(2027, 1, 3), 'Found from SMS'),
  Policy('Home', 'Our home', 4000000, 6200, Ymd(2027, 8, 20), 'Found from email'),
];

int daysBetween(Ymd a, Ymd b) =>
    DateTime.utc(b.y, b.m, b.d).difference(DateTime.utc(a.y, a.m, a.d)).inDays;

String dayLabel(Ymd d) => '${d.d} ${monthNames[d.m - 1]}${d.y == today.y ? '' : ' ${d.y}'}';

// ---- this month, read through the same rules the phone will use on real messages ----
const _sampleMessages = [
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
  final items = [
    for (final m in _sampleMessages)
      if (parseSms(m, received: today) case final t?) classify(t),
  ];
  return monthSummary(items, 2026, 12);
}
