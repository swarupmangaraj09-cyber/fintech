import '../core/categorise.dart';
import '../core/senders.dart';
import '../core/sms.dart';
import '../core/types.dart';
import '../platform/sms_inbox.dart';
import 'stored.dart';

/// A bank message that has an amount in it but that we did not count as a payment.
/// [masked] is safe to copy: long numbers and UPI ids are hidden.
class SkippedSms {
  final String sender, masked;
  final Ymd day;
  const SkippedSms(this.sender, this.day, this.masked);
}

class ScanResult {
  final List<StoredTxn> txns;
  final List<SkippedSms> skipped;
  final int bankMessages;
  const ScanResult(this.txns, this.skipped, this.bankMessages);
}

final _money = RegExp(r'(?:rs\.?|inr|₹)\s*\d', caseSensitive: false);
final _notPayment = RegExp(r'\botp\b|one.?time|do not share|never share|pre-?approved', caseSensitive: false);

/// Hides account numbers, phone numbers and UPI ids so a message can be shared safely.
/// Amounts, dates and words are kept so the message can still be understood.
String maskForSharing(String body) => body
    .replaceAllMapped(RegExp(r'[\w.\-]+@[\w.\-]+'), (_) => 'xxx@xxx')
    .replaceAllMapped(RegExp(r'\d{5,}'), (m) => 'X' * m[0]!.length);

Ymd _day(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return Ymd(d.year, d.month, d.day);
}

/// Turns the bank messages from the phone into payments. Messages from any other sender are
/// ignored here as well, even if the phone handed them over.
ScanResult scanMessages(List<RawSms> raws) {
  final txns = <StoredTxn>[];
  final skipped = <SkippedSms>[];
  final seen = <String>{};
  var bankMessages = 0;
  for (final r in raws) {
    final bank = bankHeader(r.sender);
    if (bank == null) continue;
    bankMessages++;
    final id = 'sms:${r.id}';
    if (!seen.add(id)) continue;
    final received = _day(r.dateMs);
    final t = parseSms(r.body, received: received);
    if (t == null) {
      if (_money.hasMatch(r.body) && !_notPayment.hasMatch(r.body)) {
        skipped.add(SkippedSms(r.sender, received, maskForSharing(r.body)));
      }
      continue;
    }
    final c = classify(t);
    txns.add(StoredTxn(
      id: id,
      day: t.day,
      amountPaise: t.amountPaise,
      direction: t.direction,
      source: t.source,
      party: t.party,
      bank: bank,
      account: t.account,
      kind: c.kind,
      category: c.category,
      why: c.why,
    ));
  }
  return ScanResult(txns, skipped.take(200).toList(), bankMessages);
}
