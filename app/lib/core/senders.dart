library;

/// Which message senders the app reads. Only these banks, nothing else on the phone.
///
/// Indian banks send from a short name such as "JD-KOTAKB-S": a two-letter prefix
/// (operator and area), the bank's name, and a one-letter ending. The ending tells
/// what kind of message it is: S = service, T = transaction. Promotional (P) and
/// government (G) messages are not read. A sender with no prefix or ending, such as
/// "KOTAKB", is read too.
const bankHeaders = <String>{'KOTAKB', 'CBSBI', 'SBIPSG', 'HDFCBK'};

const _readEndings = {'S', 'T'};

final _sender = RegExp(r'^(?:[A-Z]{2}-)?([A-Z0-9]{3,10})(?:-([A-Z]))?$');

/// The bank's name inside a sender such as "VM-HDFCBK-T", or null if this is not one of
/// the senders we read.
String? bankHeader(String sender, {Set<String> allowed = bankHeaders}) {
  final m = _sender.firstMatch(sender.trim().toUpperCase());
  if (m == null) return null;
  final header = m[1]!;
  final ending = m[2];
  if (!allowed.contains(header)) return null;
  if (ending != null && !_readEndings.contains(ending)) return null;
  return header;
}

bool isBankSender(String sender) => bankHeader(sender) != null;
