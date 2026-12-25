import 'package:flutter/foundation.dart';

import 'core/caps.dart';
import 'core/news_gate.dart';
import 'core/senders.dart';
import 'core/types.dart';
import 'data/importer.dart';
import 'data/ledger.dart';
import 'data/news.dart';
import 'data/stored.dart';
import 'platform/sms_inbox.dart';

enum SmsState { unknown, unsupported, notAsked, denied, granted }

Ymd _now() {
  final d = DateTime.now();
  return Ymd(d.year, d.month, d.day);
}

/// What the person can change on screen, and where the figures come from.
/// Until the phone has read some bank messages the screens show sample figures.
class AppModel extends ChangeNotifier {
  AppModel({SmsInbox? inbox, LedgerStore? store, Ymd Function()? clock})
      : _inbox = inbox ?? ChannelSmsInbox(),
        _store = store,
        _clock = clock ?? _now;

  final SmsInbox _inbox;
  LedgerStore? _store;
  final Ymd Function() _clock;
  LedgerData _data = LedgerData();

  Ledger ledger = Ledger.sample();
  SmsState sms = SmsState.unknown;
  bool scanning = false;
  bool promptHidden = false;
  String? error;
  List<SkippedSms> skipped = const [];
  int get bankMessages => _data.lastBankMessages;
  DateTime? get lastScan => _data.lastScan;

  /// Monthly caps in rupees, by category.
  final Map<String, int> capsRupees = {'transport': 5000, 'food': 15000};
  final Set<String> paid = {};
  String taxYear = '2026-27';
  bool parentsSenior = false;

  // ---------- start up ----------

  Future<void> init() async {
    try {
      if (_store == null) {
        final dir = await _inbox.filesDir();
        if (dir != null) _store = FileLedgerStore(dir);
      }
      _data = await (_store?.load() ?? Future.value(LedgerData()));
      _rebuild();
      if (!await _inbox.supported) {
        sms = SmsState.unsupported;
      } else if (await _inbox.granted()) {
        sms = SmsState.granted;
      } else {
        sms = _data.smsAsked ? SmsState.denied : SmsState.notAsked;
      }
    } catch (_) {
      sms = SmsState.unsupported;
    }
    notifyListeners();
    if (sms == SmsState.granted) await scan();
  }

  void _rebuild() {
    ledger = _data.txns.isEmpty ? Ledger.sample() : Ledger.fromStored(_data.txns, _data.choices, _clock());
    if (_data.caps != null) {
      capsRupees
        ..clear()
        ..addAll(_data.caps!);
    } else if (ledger.real) {
      capsRupees.clear(); // the sample limits mean nothing for real figures
    }
  }

  Future<void> _save() async {
    try {
      await _store?.save(_data);
    } catch (_) {
      error = 'Could not save on this phone.';
    }
  }

  // ---------- reading messages ----------

  Future<void> allowSms() async {
    _data.smsAsked = true;
    await _save();
    try {
      sms = await _inbox.request() ? SmsState.granted : SmsState.denied;
    } catch (_) {
      sms = SmsState.denied;
    }
    notifyListeners();
    if (sms == SmsState.granted) await scan();
  }

  void hidePrompt() {
    promptHidden = true;
    notifyListeners();
  }

  Future<void> scan() async {
    if (scanning) return;
    scanning = true;
    error = null;
    notifyListeners();
    try {
      final now = _clock();
      final since = DateTime(now.y, now.m - 13, 1).millisecondsSinceEpoch; // a little over 12 months
      final raws = await _inbox.read(headers: bankHeaders.toList(), sinceMs: since);
      final result = scanMessages(raws);
      final byId = {for (final t in _data.txns) t.id: t};
      for (final t in result.txns) {
        byId[t.id] = t; // a new reading replaces an old one
      }
      _data
        ..txns = byId.values.toList()
        ..lastScan = DateTime.now()
        ..lastBankMessages = result.bankMessages;
      skipped = result.skipped;
      _rebuild();
      await _save();
    } catch (_) {
      error = 'Could not read messages. Check that the permission is still on.';
    }
    scanning = false;
    notifyListeners();
  }

  // ---------- the person's own changes ----------

  void choose(StoredTxn t, String? choice) {
    final key = choiceKey(t);
    if (choice == null) {
      _data.choices.remove(key);
    } else {
      _data.choices[key] = choice;
    }
    _rebuild();
    _save();
    notifyListeners();
  }

  String? choiceFor(StoredTxn t) => _data.choices[choiceKey(t)];

  void setCap(String category, int? rupees) {
    if (rupees == null || rupees <= 0) {
      capsRupees.remove(category);
    } else {
      capsRupees[category] = rupees;
    }
    _data.caps = Map.of(capsRupees);
    _save();
    notifyListeners();
  }

  void togglePaid(String id) {
    paid.contains(id) ? paid.remove(id) : paid.add(id);
    notifyListeners();
  }

  void setTaxYear(String y) {
    taxYear = y;
    notifyListeners();
  }

  void setSenior(bool v) {
    parentsSenior = v;
    notifyListeners();
  }

  /// Removes everything this app saved on the phone and goes back to sample figures.
  Future<void> deleteEverything() async {
    try {
      await _store?.clear();
    } catch (_) {}
    _data = LedgerData();
    skipped = const [];
    capsRupees
      ..clear()
      ..addAll({'transport': 5000, 'food': 15000});
    _rebuild();
    notifyListeners();
  }

  // ---------- news ----------

  /// Notes that pass the outlet rule.
  List<NewsNote> get visibleNews => [
        for (final n in newsNotes)
          if (evaluateNews(n.outlets + n.international, internationalEvent: n.international.isNotEmpty).ok) n,
      ];

  /// Alerts for categories that have a cap: near it, over it, or news that may push it up.
  List<CapAlert> alerts() {
    final reasons = <String, List<String>>{};
    for (final n in visibleNews) {
      final t = newsTouches[n.id];
      if (t == null) continue;
      for (final c in t.cats) {
        reasons.putIfAbsent(c, () => []).add(t.why);
      }
    }
    return capAlerts(
      ledger.spentPaise,
      {for (final e in capsRupees.entries) e.key: e.value * 100},
      reasons,
    );
  }
}

AppModel model = AppModel();
