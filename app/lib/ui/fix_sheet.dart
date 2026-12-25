import 'package:flutter/material.dart';

import '../data/ledger.dart';
import '../data/stored.dart';
import '../model.dart';
import 'widgets.dart';

/// Lets the person say where one payment belongs. The choice applies to every payment to
/// the same payee, now and later.
Future<void> showFixSheet(BuildContext context, StoredTxn t) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _FixSheet(t),
  );
}

class _FixSheet extends StatelessWidget {
  final StoredTxn t;
  const _FixSheet(this.t);

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final debit = t.direction == 'debit';
    final who = t.party.isEmpty ? 'this payment' : t.party;
    final current = model.choiceFor(t);

    Widget option(String label, String choice) => ListTile(
          dense: true,
          title: Text(label),
          trailing: current == choice ? const Icon(Icons.check) : null,
          onTap: () {
            model.choose(t, choice);
            Navigator.of(context).pop();
          },
        );

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${debit ? 'Paid' : 'Received'} ${rs((t.amountPaise + 50) ~/ 100)} · $who',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            Text('${t.day.d}/${t.day.m}/${t.day.y}. Counted now as: ${_now(t, current)}.', style: text.bodySmall),
            const SizedBox(height: 4),
            Text(
                t.party.isEmpty
                    ? 'This applies to this payment only.'
                    : 'This applies to every payment to $who, now and later.',
                style: text.bodySmall),
            const Divider(),
            if (debit) ...[
              for (final e in categoryNames.entries) option('Spending: ${e.value}', 'spent:${e.key}'),
              for (final e in investNames.entries) option('Investing: ${e.value}', 'invested:${e.key}'),
            ] else
              option('Income', 'income'),
            option('Not spending or income (money moved between my own accounts)', 'skip'),
            if (current != null)
              ListTile(
                dense: true,
                title: const Text('Go back to what the app decided'),
                onTap: () {
                  model.choose(t, null);
                  Navigator.of(context).pop();
                },
              ),
          ]),
        ),
      ),
    );
  }

  String _now(StoredTxn t, String? choice) {
    final c = applyChoice(t, choice);
    switch (c.kind) {
      case 'spent':
        return 'spending on ${categoryNames[c.category] ?? c.category}';
      case 'invested':
        return 'investing in ${investNames[c.category] ?? c.category}';
      case 'income':
        return 'income';
      case 'transfer':
        return 'not counted';
      case 'refund':
        return 'a refund, not counted';
      default:
        return 'not sorted yet';
    }
  }
}
