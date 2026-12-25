import 'package:flutter/foundation.dart';

import 'core/caps.dart';
import 'core/news_gate.dart';
import 'data/news.dart';
import 'data/sample.dart';

/// What the person can change on screen. Kept simple for now: it lives in memory.
/// Saving to the phone and the server comes with sign-in.
class AppModel extends ChangeNotifier {
  /// Monthly caps in rupees, by category.
  final Map<String, int> capsRupees = {'transport': 5000, 'food': 15000};
  final Set<String> paid = {};
  String taxYear = '2026-27';
  bool parentsSenior = false;

  void setCap(String category, int? rupees) {
    if (rupees == null || rupees <= 0) {
      capsRupees.remove(category);
    } else {
      capsRupees[category] = rupees;
    }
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
      {for (final c in categories) c.id: c.amount * 100},
      {for (final e in capsRupees.entries) e.key: e.value * 100},
      reasons,
    );
  }
}

final model = AppModel();
