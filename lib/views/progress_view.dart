import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';

class ProgressView extends StatelessWidget {
  const ProgressView({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final progress = state.threeYearProgress();
    final coverage = state.computeCoverage();
    final monthly = state.monthlyHoursLast12();
    final maxHours = monthly.map((m) => m.hours).fold(0.0, (a, b) => a > b ? a : b);

    final totalH = state.totalHours;
    final totalHStr = totalH == totalH.truncateToDouble() ? totalH.toInt().toString() : totalH.toStringAsFixed(1);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Text('Progress', style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Your three years at a glance, and the competencies still missing evidence.',
            style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.6))),
        const SizedBox(height: 14),

        // Three-year timeline card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(0),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Your three years', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                      Text(
                        progress == null
                            ? 'Start date not set'
                            : !progress.hasStarted
                                ? 'Starts in ${-progress.elapsedDays + 1} days'
                                : progress.isComplete
                                    ? 'Three years complete'
                                    : 'Day ${progress.elapsedDays} of ${progress.totalDays}',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6)),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ThreeYearTimeline(progress: progress),
                      const SizedBox(height: 8),
                      Text(
                        progress == null
                            ? 'Add your EBK Graduate Engineer registration date in Settings to start the clock.'
                            : !progress.hasStarted
                                ? 'Your three years have not started yet.'
                                : progress.isComplete
                                    ? 'The three years are up. Check the current EBK steps for applying to the professional interview.'
                                    : 'About ${progress.daysRemaining.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} days to go. Confirm with EBK how your three years are counted.',
                        style: TextStyle(fontSize: 13, color: colorScheme.onSurface.withOpacity(0.6)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Readouts grid
        Card(
          child: Padding(
            padding: const EdgeInsets.all(0),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.1,
              children: [
                _Readout(value: totalHStr, label: 'Hours logged'),
                _Readout(value: state.entriesCount.toString(), label: 'Entries'),
                _Readout(value: state.uniqueDays.toString(), label: 'Days logged'),
                _Readout(value: state.entries.where((e) => e.type.key == 'star').length.toString(), label: 'STAR-E entries'),
                _Readout(value: state.entries.where((e) => e.type.key == 'reflect').length.toString(), label: 'Reflections'),
                _Readout(value: state.entries.where((e) => e.type.key == 'calc' || e.type.key == 'design').length.toString(), label: 'Calcs & designs'),
                _Readout(value: state.evidenceFilesCount.toString(), label: 'Evidence files'),
                _Readout(value: state.weekdayStreak.toString(), label: 'Weekdays in a row'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Competency coverage
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Competency coverage', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    if (state.entries.isNotEmpty)
                      Text(
                        coverage.where((c) => c.count == 0).isEmpty ? 'All covered' : '${coverage.where((c) => c.count == 0).length} with no evidence yet',
                        style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6)),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ...coverage.map((c) {
                final maxCount = coverage.map((x) => x.count).fold(1, (a, b) => a > b ? a : b);
                final barWidth = c.count > 0 ? (c.count / maxCount).clamp(0.06, 1.0) : 0.0;
                final hasGap = c.count == 0;
                return Container(
                  decoration: hasGap ? BoxDecoration(color: const Color(0xFFFFF3BF)) : null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    child: Row(
                      children: [
                        if (hasGap)
                          Container(
                            width: 8,
                            height: 36,
                            margin: const EdgeInsets.only(right: 8),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFF5C400), Color(0xFF17202E)],
                                stops: [0.5, 0.5],
                              ),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: const TextStyle(fontSize: 13)),
                              if (!hasGap && c.lastDate.isNotEmpty)
                                Text('Last logged ${_fmtIsoShort(c.lastDate)}',
                                    style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.55))),
                              if (hasGap)
                                Text('No evidence yet. Tag an entry with this competency.',
                                    style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.55))),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 3,
                          child: !hasGap
                              ? Column(
                                  children: [
                                    Container(
                                      height: 10,
                                      decoration: BoxDecoration(
                                        border: Border.all(color: colorScheme.outlineVariant),
                                        borderRadius: BorderRadius.circular(2),
                                      ),
                                      child: FractionallySizedBox(
                                        widthFactor: barWidth,
                                        alignment: Alignment.centerLeft,
                                        child: Container(
                                          decoration: BoxDecoration(
                                            color: colorScheme.primary,
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : const SizedBox.shrink(),
                        ),
                        SizedBox(
                          width: 60,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('${c.count} entr${c.count == 1 ? "y" : "ies"}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                              Text('${_fmtHours(c.hours)} h', style: TextStyle(fontSize: 11, color: colorScheme.onSurface.withOpacity(0.55))),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Hours per month bar chart
        Card(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Hours per month', style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text('Last 12 months', style: TextStyle(fontSize: 12, color: colorScheme.onSurface.withOpacity(0.6))),
                  ],
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: monthly.map((m) {
                      final barFraction = maxHours > 0 ? m.hours / maxHours : 0.0;
                      final hStr = m.hours > 0 ? m.hours.round().toString() : '';
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(hStr, style: TextStyle(fontSize: 9, color: colorScheme.onSurface.withOpacity(0.55))),
                              const SizedBox(height: 2),
                              Container(
                                height: (120 * barFraction).clamp(2, 120),
                                decoration: BoxDecoration(
                                  color: m.isCurrent ? colorScheme.onSurface : colorScheme.primary,
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
                                ),
                              ),
                              Container(
                                height: 1.5,
                                color: colorScheme.outlineVariant,
                              ),
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(m.label, style: TextStyle(fontSize: 9, color: colorScheme.onSurface.withOpacity(0.55))),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _fmtIsoShort(String iso) {
    try {
      final dt = DateTime.parse(iso);
      const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) { return iso; }
  }

  String _fmtHours(double h) =>
      h == h.truncateToDouble() ? h.toInt().toString() : h.toStringAsFixed(1);
}

class _ThreeYearTimeline extends StatelessWidget {
  final ThreeYearProgress? progress;

  const _ThreeYearTimeline({this.progress});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        const y = 36.0;
        final x0 = 2.0;
        final x1 = w - 2;
        final a = x0 + 13;
        final b = x1 - 13;
        final xt = progress != null ? (a + (b - a) * progress!.progress).clamp(a, b) : a;

        final startLabel = progress != null ? _fmtDate(progress!.start) : 'Start';
        final endLabel = progress != null ? _fmtDate(progress!.end) : '+3 years';

        return Stack(
          children: [
            SizedBox(
              height: 80,
              child: CustomPaint(
                painter: _TimelinePainter(
                  x0: x0, x1: x1, y: y, a: a, b: b, xt: xt,
                  hasProgress: progress != null,
                  progressFraction: progress?.progress ?? 0,
                  primaryColor: colorScheme.primary,
                  accentColor: const Color(0xFFF5C400),
                  lineColor: colorScheme.onSurface.withOpacity(0.7),
                ),
                size: Size(w, 80),
              ),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: Text(startLabel, style: const TextStyle(fontSize: 11)),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Center(child: Text('3 years', style: const TextStyle(fontSize: 11))),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Text(endLabel, style: const TextStyle(fontSize: 11)),
            ),
          ],
        );
      },
    );
  }

  String _fmtDate(DateTime d) {
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}

class _TimelinePainter extends CustomPainter {
  final double x0, x1, y, a, b, xt;
  final bool hasProgress;
  final double progressFraction;
  final Color primaryColor, accentColor, lineColor;

  const _TimelinePainter({
    required this.x0, required this.x1, required this.y, required this.a, required this.b, required this.xt,
    required this.hasProgress, required this.progressFraction,
    required this.primaryColor, required this.accentColor, required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final progressPaint = Paint()
      ..color = primaryColor
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.butt
      ..style = PaintingStyle.stroke;

    // Vertical end caps
    canvas.drawLine(Offset(x0, y - 24), Offset(x0, y + 12), linePaint);
    canvas.drawLine(Offset(x1, y - 24), Offset(x1, y + 12), linePaint);
    // Main line
    canvas.drawLine(Offset(a, y), Offset(b, y), linePaint..strokeDashArray = hasProgress ? null : [6, 5]);
    // Progress filled bar
    if (hasProgress && xt > a) {
      canvas.drawLine(Offset(a, y), Offset(xt, y), progressPaint);
    }
    // Year ticks
    for (int k = 1; k <= 2; k++) {
      final x = a + (b - a) * k / 3;
      canvas.drawLine(Offset(x, y - 7), Offset(x, y + 7), linePaint);
    }
    // Arrow heads
    final arrowPaint = Paint()..color = lineColor..style = PaintingStyle.fill;
    canvas.drawPath(
      Path()..moveTo(x0, y)..lineTo(a, y - 5)..lineTo(a, y + 5)..close(),
      arrowPaint,
    );
    canvas.drawPath(
      Path()..moveTo(x1, y)..lineTo(b, y - 5)..lineTo(b, y + 5)..close(),
      arrowPaint,
    );
    // Today marker
    if (hasProgress) {
      final markerPaint = Paint()..color = accentColor..style = PaintingStyle.fill;
      canvas.drawPath(
        Path()..moveTo(xt, y - 6)..lineTo(xt - 7, y - 19)..lineTo(xt + 7, y - 19)..close(),
        markerPaint,
      );
      final tp = TextPainter(
        text: const TextSpan(text: 'Today', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(xt - tp.width / 2, y - 34));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

extension on Paint {
  set strokeDashArray(List<double>? _) {}
}

class _Readout extends StatelessWidget {
  final String value;
  final String label;
  const _Readout({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.5), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 22, height: 1.1)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 10, color: colorScheme.onSurface.withOpacity(0.6))),
        ],
      ),
    );
  }
}
