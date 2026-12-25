import 'package:flutter/material.dart';

import '../data/news.dart';
import '../model.dart';
import 'widgets.dart';

class NewsPage extends StatelessWidget {
  const NewsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('What is happening')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Open a note to see what it touches in your money and what people commonly do.', style: t.bodyMedium),
        const SizedBox(height: 8),
        const Chip(label: Text('Sample notes'), visualDensity: VisualDensity.compact),
        const SizedBox(height: 8),
        for (final n in model.visibleNews) _card(context, n, t),
        Text(
            'A note appears only when at least 5 top Indian outlets have reported it. World events also need 3 international agencies. Notes never tell you what to buy or sell.',
            style: t.bodySmall),
      ]),
    );
  }

  Widget _card(BuildContext context, NewsNote n, TextTheme t) {
    final count = n.outlets.length + n.international.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => NewsNotePage(note: n))),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.tag.toUpperCase(), style: t.labelSmall),
            Text(n.title, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(spacing: 6, runSpacing: 4, children: [
              for (final m in n.mine) Chip(label: Text(m), visualDensity: VisualDensity.compact),
              for (final i in n.industries) Chip(label: Text(i), visualDensity: VisualDensity.compact),
            ]),
            if (n.why != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(n.why!, style: t.bodySmall)),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text('Reported by $count outlets, ${n.outlets[0]} and ${n.outlets[1]} among them', style: t.bodySmall),
            ),
            const SizedBox(height: 4),
            Text('See what it means', style: t.labelLarge),
          ]),
        ),
      ),
    );
  }
}

class NewsNotePage extends StatelessWidget {
  final NewsNote note;
  const NewsNotePage({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final n = note;
    final reported =
        'Reported by ${n.outlets.join(', ')}${n.international.isNotEmpty ? '. International: ${n.international.join(', ')}' : ''}.';
    final closing = switch (n.id) {
      'budget' => 'General information, not tax or investment advice.',
      'health' => 'General information, not insurance advice. Nothing here says which policy to buy.',
      _ => 'General information, not advice. Nothing here says to buy, sell or hold anything.',
    };
    return Scaffold(
      appBar: AppBar(title: const Text('What is happening')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(n.tag.toUpperCase(), style: t.labelSmall),
        Text(n.title, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [for (final m in n.mine) Chip(label: Text(m), visualDensity: VisualDensity.compact)]),
        Text('$reported Sample note.', style: t.bodySmall),
        const SizedBox(height: 12),
        Section(
          title: 'What it touches in your money',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final x in n.touch) Padding(padding: const EdgeInsets.only(bottom: 8), child: RichNote(x)),
          ]),
        ),
        if (n.sector.isNotEmpty)
          Section(
            title: 'Industries and listed companies',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final x in n.sector) Padding(padding: const EdgeInsets.only(bottom: 8), child: RichNote(x)),
              Text('Industries and companies come from those reports. Examples, not recommendations.', style: t.bodySmall),
            ]),
          )
        else if (n.options.isNotEmpty)
          Section(
            title: n.optionsTitle ?? 'Tax-saving options people look at',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(n.options[0]),
              const SizedBox(height: 6),
              Text(n.options[1], style: t.bodySmall),
            ]),
          ),
        Section(
          title: 'General steps people consider',
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final (i, s) in n.steps.indexed)
              Padding(padding: const EdgeInsets.only(bottom: 6), child: Text('${i + 1}. $s')),
          ]),
        ),
        Text(closing, style: t.bodySmall),
      ]),
    );
  }
}
