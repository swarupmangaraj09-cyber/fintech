/// A calendar day, with no time of day (so there is no time-zone trouble).
class Ymd implements Comparable<Ymd> {
  final int y, m, d;
  const Ymd(this.y, this.m, this.d);

  /// Returns null if the day does not exist (for example 31 February).
  static Ymd? tryCreate(int y, int m, int d) {
    if (y < 1 || y > 9999 || m < 1 || m > 12 || d < 1) return null;
    if (d > daysInMonth(y, m)) return null;
    return Ymd(y, m, d);
  }

  static int daysInMonth(int y, int m) {
    const days = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
    final leap = (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;
    return (m == 2 && leap) ? 29 : days[m - 1];
  }

  /// Reads "2026-12-21".
  factory Ymd.parse(String s) {
    final p = s.split('-');
    return Ymd(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  String iso() =>
      '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';

  @override
  int compareTo(Ymd other) =>
      y != other.y ? y.compareTo(other.y) : (m != other.m ? m.compareTo(other.m) : d.compareTo(other.d));

  @override
  bool operator ==(Object other) => other is Ymd && other.y == y && other.m == m && other.d == d;

  @override
  int get hashCode => Object.hash(y, m, d);

  @override
  String toString() => iso();
}

/// One money movement read from a bank or card message.
/// Money is always whole paise (an int), never a decimal, so there is no rounding drift.
class Txn {
  final Ymd day;
  final int amountPaise; // always positive
  final String direction; // "debit" (out) or "credit" (in)
  final String source; // "bank" or "card"
  final String party;
  final String? account; // last digits only
  final String raw;
  const Txn({
    required this.day,
    required this.amountPaise,
    required this.direction,
    required this.source,
    required this.party,
    required this.account,
    required this.raw,
  });
}

class Classified {
  final Txn txn;
  final String kind; // income | spent | invested | transfer | refund | unsorted
  final String? category;
  final String why;
  const Classified(this.txn, this.kind, this.category, this.why);
}
