import 'package:flutter/material.dart';

import '../model.dart';
import 'widgets.dart';

/// What the app has read, what it skipped, and a way to wipe it.
class DataPage extends StatelessWidget {
  const DataPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Your data')),
      body: ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          final last = model.lastScan;
          return ListView(padding: const EdgeInsets.all(16), children: [
            Section(
              title: 'Bank messages',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(switch (model.sms) {
                  SmsState.granted => 'Reading is on.',
                  SmsState.denied => 'Reading is off. You can turn it on in Android settings, under Apps, Finance Manager, Permissions.',
                  SmsState.notAsked => 'Not turned on yet.',
                  SmsState.unsupported => 'This phone cannot read messages. Figures stay as samples.',
                  SmsState.unknown => 'Checking.',
                }),
                if (last != null) ...[
                  const SizedBox(height: 6),
                  Text('Last read: ${last.day}/${last.month}/${last.year} at ${last.hour.toString().padLeft(2, '0')}:${last.minute.toString().padLeft(2, '0')}.'),
                  Text('Bank messages found: ${model.bankMessages}. Payments counted: ${model.ledger.byId.length}. '
                      'Messages with an amount that were not counted: ${model.skipped.length}.'),
                ],
                if (model.error != null) WarnText(model.error!),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  if (model.sms == SmsState.granted)
                    FilledButton(
                      onPressed: model.scanning ? null : model.scan,
                      child: Text(model.scanning ? 'Reading…' : 'Read messages again'),
                    ),
                  if (model.sms == SmsState.notAsked || model.sms == SmsState.denied)
                    FilledButton(onPressed: model.allowSms, child: const Text('Allow reading bank messages')),
                ]),
              ]),
            ),
            Section(
              title: 'What is kept on this phone',
              child: Text(
                  'For each payment: the date, the amount, who was paid, and the category. The text of the message is not kept. '
                  'Nothing is sent anywhere yet.',
                  style: t.bodyMedium),
            ),
            if (model.skipped.isNotEmpty)
              Section(
                title: 'Messages with an amount that we did not count',
                subtitle:
                    'Most are bills due, balance alerts or offers, and that is right. If one is a real payment, long-press it to copy, '
                    'then send it to me so the reader can learn it. Account numbers and UPI ids are already hidden. Check for names before you share.',
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final s in model.skipped.take(40))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${s.sender} · ${s.day.d}/${s.day.m}/${s.day.y}', style: t.labelSmall),
                        SelectableText(s.masked, style: t.bodySmall),
                      ]),
                    ),
                ]),
              ),
            Section(
              title: 'Delete my data',
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Removes everything this app saved on the phone: payments, your category choices and limits. Your messages are not touched.'),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Delete everything the app saved?'),
                        content: const Text('The app goes back to sample figures. You can read your messages again after.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (ok == true) await model.deleteEverything();
                  },
                  child: const Text('Delete my data from this phone'),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}
