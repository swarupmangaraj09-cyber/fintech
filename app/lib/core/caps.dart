/// Category caps: warn at 80%, again when over, and when news may push a category up.
library;

class CapAlert {
  final String category;
  final String level; // "near" | "over" | "news"
  final String text;
  const CapAlert(this.category, this.level, this.text);
}

/// [spentPaise] and [capsPaise] map a category to paise. [news] maps a category to plain sentences.
/// A news alert is raised only for categories that have a cap, because the cap is what the person
/// asked to be warned about. A cap of zero or less is ignored.
List<CapAlert> capAlerts(
  Map<String, int> spentPaise,
  Map<String, int> capsPaise, [
  Map<String, List<String>> news = const {},
]) {
  final out = <CapAlert>[];
  capsPaise.forEach((cat, cap) {
    if (cap <= 0) return;
    final spent = spentPaise[cat] ?? 0;
    if (spent >= cap) {
      out.add(CapAlert(cat, 'over', '${_rs(spent)} spent, over your ${_rs(cap)} cap.'));
    } else if (spent * 5 >= cap * 4) {
      out.add(CapAlert(cat, 'near', '${_rs(spent)} of your ${_rs(cap)} cap used.'));
    }
    for (final why in news[cat] ?? const <String>[]) {
      out.add(CapAlert(cat, 'news', why));
    }
  });
  return out;
}

String _rs(int paise) => formatInr(paise);

/// Indian digit grouping: 120000 rupees -> "₹1,20,000". Whole rupees; paise are rounded half up.
String formatInr(int paise) {
  final neg = paise < 0;
  final rupees = ((paise.abs() + 50) ~/ 100).toString();
  var s = rupees;
  if (rupees.length > 3) {
    var head = rupees.substring(0, rupees.length - 3);
    final tail = rupees.substring(rupees.length - 3);
    final parts = <String>[];
    while (head.length > 2) {
      parts.insert(0, head.substring(head.length - 2));
      head = head.substring(0, head.length - 2);
    }
    if (head.isNotEmpty) parts.insert(0, head);
    s = [...parts, tail].join(',');
  }
  return '${neg ? '-' : ''}₹$s';
}
