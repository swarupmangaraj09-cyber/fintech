import 'dart:convert';
import 'dart:io';

import '../core/types.dart';

/// One payment kept on the phone. It has the date, the amount, who was paid and how it was
/// sorted. It does not have the message text.
class StoredTxn {
  final String id; // "sms:<number the phone gave the message>"
  final Ymd day;
  final int amountPaise;
  final String direction, source, party, bank;
  final String? account;
  final String kind; // income | spent | invested | transfer | refund | unsorted
  final String? category;
  final String why;
  const StoredTxn({
    required this.id,
    required this.day,
    required this.amountPaise,
    required this.direction,
    required this.source,
    required this.party,
    required this.bank,
    required this.account,
    required this.kind,
    required this.category,
    required this.why,
  });

  Classified toClassified() => Classified(
        Txn(
          day: day,
          amountPaise: amountPaise,
          direction: direction,
          source: source,
          party: party,
          account: account,
          raw: '',
        ),
        kind,
        category,
        why,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'day': day.iso(),
        'amount': amountPaise,
        'dir': direction,
        'src': source,
        'party': party,
        'bank': bank,
        'acct': account,
        'kind': kind,
        'cat': category,
        'why': why,
      };

  static StoredTxn? fromJson(Object? j) {
    try {
      final m = j as Map<String, dynamic>;
      final day = Ymd.tryCreate(
          int.parse((m['day'] as String).substring(0, 4)),
          int.parse((m['day'] as String).substring(5, 7)),
          int.parse((m['day'] as String).substring(8, 10)));
      final amount = m['amount'] as int;
      if (day == null || amount <= 0) return null;
      return StoredTxn(
        id: m['id'] as String,
        day: day,
        amountPaise: amount,
        direction: m['dir'] as String,
        source: m['src'] as String,
        party: m['party'] as String,
        bank: m['bank'] as String,
        account: m['acct'] as String?,
        kind: m['kind'] as String,
        category: m['cat'] as String?,
        why: m['why'] as String,
      );
    } catch (_) {
      return null; // a damaged row is skipped, never a crash
    }
  }
}

/// Everything the app keeps on the phone.
class LedgerData {
  List<StoredTxn> txns;
  Map<String, String> choices; // the person's own category choices
  Map<String, int>? caps; // monthly limits in rupees; null = never saved
  bool smsAsked;
  DateTime? lastScan;
  int lastBankMessages;
  LedgerData({
    List<StoredTxn>? txns,
    Map<String, String>? choices,
    this.caps,
    this.smsAsked = false,
    this.lastScan,
    this.lastBankMessages = 0,
  })  : txns = txns ?? [],
        choices = choices ?? {};

  String encode() => jsonEncode({
        'v': 1,
        'txns': [for (final t in txns) t.toJson()],
        'choices': choices,
        'caps': caps,
        'smsAsked': smsAsked,
        'lastScan': lastScan?.toIso8601String(),
        'lastBank': lastBankMessages,
      });

  static LedgerData decode(String text) {
    try {
      final m = jsonDecode(text) as Map<String, dynamic>;
      return LedgerData(
        txns: [
          for (final j in (m['txns'] as List? ?? const []))
            if (StoredTxn.fromJson(j) case final t?) t,
        ],
        choices: {
          for (final e in ((m['choices'] as Map?) ?? const {}).entries) '${e.key}': '${e.value}',
        },
        caps: m['caps'] == null
            ? null
            : {for (final e in (m['caps'] as Map).entries) '${e.key}': (e.value as num).toInt()},
        smsAsked: m['smsAsked'] == true,
        lastScan: m['lastScan'] == null ? null : DateTime.tryParse(m['lastScan'] as String),
        lastBankMessages: (m['lastBank'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      return LedgerData();
    }
  }
}

abstract class LedgerStore {
  Future<LedgerData> load();
  Future<void> save(LedgerData data);
  Future<void> clear();
}

class MemoryLedgerStore implements LedgerStore {
  String? _text;
  @override
  Future<LedgerData> load() async => _text == null ? LedgerData() : LedgerData.decode(_text!);
  @override
  Future<void> save(LedgerData data) async => _text = data.encode();
  @override
  Future<void> clear() async => _text = null;
}

/// A file in the app's private folder. Other apps cannot open it.
class FileLedgerStore implements LedgerStore {
  final File _file;
  FileLedgerStore(String dir) : _file = File('$dir/ledger.json');

  @override
  Future<LedgerData> load() async {
    try {
      if (!await _file.exists()) return LedgerData();
      return LedgerData.decode(await _file.readAsString());
    } catch (_) {
      return LedgerData();
    }
  }

  @override
  Future<void> save(LedgerData data) async {
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString(data.encode(), flush: true);
    await tmp.rename(_file.path); // a half-written file never replaces a good one
  }

  @override
  Future<void> clear() async {
    for (final f in [_file, File('${_file.path}.tmp')]) {
      if (await f.exists()) await f.delete();
    }
  }
}
