import 'package:flutter/material.dart';

import '../core/caps.dart' show formatInr;
import '../data/sample.dart';
import '../model.dart';
import 'colors.dart';

/// Whole rupees to "₹1,20,000".
String rs(int rupees) => formatInr(rupees * 100);

String compact(num n) {
  final a = n.abs();
  final s = a >= 10000000
      ? '${(a / 10000000).toStringAsFixed(2)} Cr'
      : a >= 100000
          ? '${(a / 100000).toStringAsFixed(1)} L'
          : '${(a / 1000).round()}k';
  return n < 0 ? '-$s' : s;
}

/// Text with <b>bold</b> parts.
class RichNote extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const RichNote(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium;
    final spans = <TextSpan>[];
    final re = RegExp(r'<b>(.*?)</b>');
    var i = 0;
    for (final m in re.allMatches(text)) {
      if (m.start > i) spans.add(TextSpan(text: text.substring(i, m.start)));
      spans.add(TextSpan(text: m[1], style: const TextStyle(fontWeight: FontWeight.w700)));
      i = m.end;
    }
    if (i < text.length) spans.add(TextSpan(text: text.substring(i)));
    return Text.rich(TextSpan(style: base, children: spans));
  }
}

class Section extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final Widget child;

  /// This part still shows sample figures. Marked only once the rest of the app shows real ones.
  final bool sample;
  const Section({super.key, this.title, this.subtitle, required this.child, this.sample = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (sample && model.ledger.real) Text('SAMPLE FIGURES', style: t.labelSmall?.copyWith(color: warnColor)),
          if (title != null) Text(title!, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          if (subtitle != null)
            Padding(padding: const EdgeInsets.only(top: 2), child: Text(subtitle!, style: t.bodySmall)),
          if (title != null) const SizedBox(height: 8),
          child,
        ]),
      ),
    );
  }
}

/// Shown on a page that has not moved to the person's own figures yet.
class SampleBanner extends StatelessWidget {
  const SampleBanner({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: model,
        builder: (context, _) {
          if (!model.ledger.real) return const SizedBox.shrink();
          return Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            margin: const EdgeInsets.only(bottom: 12),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Text('This page still shows sample figures. It switches to your own in a later step.'),
            ),
          );
        },
      );
}

class MoneyLine extends StatelessWidget {
  final Color? dot;
  final String label, value;
  final bool bold;
  const MoneyLine(this.label, this.value, {super.key, this.dot, this.bold = false});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(children: [
        if (dot != null) ...[
          Container(width: 10, height: 10, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 8),
        ],
        Expanded(child: Text(label, style: t)),
        Text(value, style: t?.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600)),
      ]),
    );
  }
}

class BigNumber extends StatelessWidget {
  final String label, value;
  final String? small;
  final Color? color;
  const BigNumber(this.label, this.value, {super.key, this.small, this.color});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: t.bodySmall),
      Text(value, style: t.displaySmall?.copyWith(fontWeight: FontWeight.w700, color: color)),
      if (small != null) Text(small!, style: t.bodySmall),
    ]);
  }
}

class WarnText extends StatelessWidget {
  final String text;
  const WarnText(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.error_outline, size: 16, color: warnColor),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(color: warnColor, fontSize: 13))),
        ]),
      );
}

/// A thick bar, filled to [fraction] (0 to 1).
class FillBar extends StatelessWidget {
  final double fraction;
  final Color color;
  const FillBar(this.fraction, this.color, {super.key});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: SizedBox(
          height: 10,
          child: Stack(children: [
            Positioned.fill(child: ColoredBox(color: color.withValues(alpha: 0.18))),
            FractionallySizedBox(widthFactor: fraction.clamp(0.0, 1.0), child: ColoredBox(color: color)),
          ]),
        ),
      );
}

/// Twelve months of bars. Tap a month to select it.
class MonthBars extends StatelessWidget {
  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelect;
  final Color color;
  final String label;
  final List<(int, int)> months;
  const MonthBars({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelect,
    required this.color,
    required this.label,
    this.months = sampleMonths,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label each month this year. Selected: ${monthNames[months[selected].$2 - 1]}, ${rs(values[selected])}',
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => onSelect((d.localPosition.dx / (w / values.length)).floor().clamp(0, values.length - 1)),
            child: CustomPaint(
              size: Size(w, 150),
              painter: _BarsPainter(values, selected, color, Theme.of(context).colorScheme.onSurfaceVariant, months),
            ),
          );
        }),
      );
}

void _text(Canvas canvas, String s, Offset at, TextStyle style, {bool centre = true, bool right = false}) {
  final tp = TextPainter(text: TextSpan(text: s, style: style), textDirection: TextDirection.ltr)..layout();
  final dx = centre ? at.dx - tp.width / 2 : (right ? at.dx - tp.width : at.dx);
  tp.paint(canvas, Offset(dx, at.dy));
}

String _letter((int, int) m) => 'JFMAMJJASOND'[m.$2 - 1];

class _BarsPainter extends CustomPainter {
  final List<int> v;
  final int sel;
  final Color color, ink;
  final List<(int, int)> months;
  _BarsPainter(this.v, this.sel, this.color, this.ink, this.months);

  @override
  void paint(Canvas canvas, Size size) {
    final n = v.length;
    final mx = v.reduce((a, b) => a > b ? a : b).clamp(1, 1 << 40);
    final slot = size.width / n;
    const top = 6.0, labelH = 18.0;
    final h = size.height - top - labelH;
    for (var i = 0; i < n; i++) {
      final bh = h * v[i] / mx;
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(i * slot + slot * 0.18, top + h - bh, slot * 0.64, bh), const Radius.circular(3));
      canvas.drawRRect(r, Paint()..color = i == sel ? color : color.withValues(alpha: 0.4));
      _text(canvas, _letter(months[i]), Offset(i * slot + slot / 2, size.height - labelH + 3),
          TextStyle(fontSize: 11, color: ink, fontWeight: i == sel ? FontWeight.w700 : FontWeight.w400));
    }
  }

  @override
  bool shouldRepaint(_BarsPainter o) => o.v != v || o.sel != sel || o.color != color || o.months != months;
}

/// A line over twelve months. It zooms in on the range, so it does not start at zero.
class MonthLine extends StatelessWidget {
  final List<int> values;
  final int selected;
  final ValueChanged<int> onSelect;
  final Color color;
  final String label;
  final List<(int, int)> months;
  const MonthLine({
    super.key,
    required this.values,
    required this.selected,
    required this.onSelect,
    required this.color,
    required this.label,
    this.months = sampleMonths,
  });

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$label each month this year. Selected: ${monthNames[months[selected].$2 - 1]}, ${rs(values[selected])}',
        child: LayoutBuilder(builder: (context, c) {
          final w = c.maxWidth;
          const left = 44.0;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) {
              final step = (w - left - 8) / (values.length - 1);
              onSelect(((d.localPosition.dx - left) / step).round().clamp(0, values.length - 1));
            },
            child: CustomPaint(
              size: Size(w, 150),
              painter: _LinePainter(values, selected, color, Theme.of(context).colorScheme.onSurfaceVariant,
                  Theme.of(context).dividerColor, months),
            ),
          );
        }),
      );
}

class _LinePainter extends CustomPainter {
  final List<int> v;
  final int sel;
  final Color color, ink, grid;
  final List<(int, int)> months;
  _LinePainter(this.v, this.sel, this.color, this.ink, this.grid, this.months);

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0, top = 8.0, labelH = 18.0;
    final n = v.length;
    final mn = v.reduce((a, b) => a < b ? a : b), mx = v.reduce((a, b) => a > b ? a : b);
    final pad = (mx - mn) * 0.2 == 0 ? mx * 0.05 : (mx - mn) * 0.2;
    final lo = mn - pad, hi = mx + pad;
    final h = size.height - top - labelH;
    double x(int i) => left + i * (size.width - left - 8) / (n - 1);
    double y(num val) => top + (1 - (val - lo) / (hi - lo)) * h;
    for (final t in [hi, (hi + lo) / 2, lo]) {
      canvas.drawLine(Offset(left, y(t)), Offset(size.width, y(t)), Paint()..color = grid);
      _text(canvas, compact(t), Offset(left - 6, y(t) - 6), TextStyle(fontSize: 10, color: ink), centre: false, right: true);
    }
    final path = Path()..moveTo(x(0), y(v[0]));
    for (var i = 1; i < n; i++) {
      path.lineTo(x(i), y(v[i]));
    }
    final area = Path.from(path)
      ..lineTo(x(n - 1), top + h)
      ..lineTo(x(0), top + h)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2
          ..strokeJoin = StrokeJoin.round);
    canvas.drawLine(Offset(x(sel), top), Offset(x(sel), top + h), Paint()..color = color.withValues(alpha: 0.5));
    canvas.drawCircle(Offset(x(sel), y(v[sel])), 4.5, Paint()..color = color);
    for (var i = 0; i < n; i++) {
      _text(canvas, _letter(months[i]), Offset(x(i), size.height - labelH + 3),
          TextStyle(fontSize: 11, color: ink, fontWeight: i == sel ? FontWeight.w700 : FontWeight.w400));
    }
  }

  @override
  bool shouldRepaint(_LinePainter o) => o.v != v || o.sel != sel || o.color != color || o.months != months;
}

/// What the selected month shows, against the year's average.
class MonthDetail extends StatelessWidget {
  final List<int> values;
  final int selected;
  final String what;
  final List<(int, int)> months;

  /// Added after the last line, for example "Sample figures."
  final String note;
  const MonthDetail({
    super.key,
    required this.values,
    required this.selected,
    required this.what,
    this.months = sampleMonths,
    this.note = 'Sample figures.',
  });

  @override
  Widget build(BuildContext context) {
    final avg = values.fold<int>(0, (a, b) => a + b) ~/ values.length;
    final v = values[selected];
    final prev = selected > 0 ? values[selected - 1] : null;
    final t = Theme.of(context).textTheme;
    String change(int a, int b) {
      if (b == 0) return '';
      final p = ((a - b) / b * 100).round();
      return p == 0 ? 'same as' : '${p.abs()}% ${p > 0 ? 'up on' : 'down on'}';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${monthNames[months[selected].$2 - 1]} ${months[selected].$1}: $what ${rs(v)}', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        Text(
            'The 12-month average is ${rs(avg)}.'
            '${prev != null ? ' ${change(v, prev)} ${monthNames[months[selected - 1].$2 - 1]} (${rs(prev)}).' : ''}',
            style: t.bodySmall),
        Text('Tap a month to see it.${note.isEmpty ? '' : ' $note'}', style: t.bodySmall),
      ]),
    );
  }
}

/// Day-based reminder text and colour.
({String text, bool urgent}) dueText(int days) {
  if (days < 0) return (text: 'Overdue by ${-days} days', urgent: true);
  if (days == 0) return (text: 'Due today', urgent: true);
  return (text: 'in $days days', urgent: days <= 7);
}
