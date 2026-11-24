import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/brand.dart';
import '../../catalog/catalog.dart';
import '../../design/components/app_progress_bar.dart';
import '../../design/tokens.dart';
import '../../domain/compare.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../attempts/attempt_card.dart';

const Color _muted = AppColors.onDarkMuted;
const Size shareCardSize = Size(360, 640);

/// Aynı seriden (sınav, alan, tür, branşta ders) bu denemeye kadar son 5 değer.
List<double> shareSeries(Attempt attempt, List<Attempt> all) {
  bool same(Attempt a) =>
      a.kind == attempt.kind &&
      a.exam == attempt.exam &&
      a.track == attempt.track &&
      (a.kind == AttemptKind.general ||
          a.results.single.subjectId == attempt.results.single.subjectId);
  final series =
      all
          .where(same)
          .where((a) => compareChronologically(a, attempt) <= 0)
          .toList()
        ..sort(compareChronologically);
  final recent = series.skip(math.max(0, series.length - 5));
  return [
    for (final a in recent)
      () {
        final total = summarizeAttempt(a).total;
        return a.kind == AttemptKind.general
            ? total.net
            : successRate(total.net, total.questionCount) * 100;
      }(),
  ];
}

/// Instagram hikâyesi oranında (9:16) gelişim kartı.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.attempt,
    required this.allAttempts,
    this.target,
    this.name,
  });

  final Attempt attempt;
  final List<Attempt> allAttempts;
  final double? target;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final total = summarizeAttempt(attempt).total;
    final isBranch = attempt.kind == AttemptKind.branch;
    final comparison = compareAttempts(
      attempt,
      findPrevious(attempt, allAttempts),
    );
    final delta = isBranch
        ? (comparison.rateDelta == null
              ? null
              : (comparison.rateDelta! * 100).roundToDouble())
        : comparison.totalDelta;
    final examName = attempt.exam == ExamType.tyt ? 'TYT' : 'AYT';
    final series = shareSeries(attempt, allAttempts);
    final goal = isBranch ? null : target;

    return SizedBox.fromSize(
      size: shareCardSize,
      child: ColoredBox(
        color: AppColors.primary,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 40, 28, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name case final name? when name.isNotEmpty)
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.surface,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              Text(
                '$examName · ${attemptLabel(attempt)}',
                style: const TextStyle(color: _muted, fontSize: 16),
              ),
              Text(
                formatFullDate(attempt.date),
                style: const TextStyle(color: _muted, fontSize: 14),
              ),
              const Spacer(),
              // "112,75" gibi uzun netler sığmazsa küçülür.
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatNet(total.net),
                      style: const TextStyle(
                        color: AppColors.surface,
                        fontSize: 72,
                        height: 1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'net',
                        style: TextStyle(color: _muted, fontSize: 20),
                      ),
                    ),
                  ],
                ),
              ),
              if (delta != null) ...[
                const SizedBox(height: AppSpacing.md),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isBranch
                        ? '${formatDelta(delta)} puan'
                        : formatDelta(delta),
                    style: const TextStyle(
                      color: AppColors.onAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              if (series.length >= 2) ...[
                Text(
                  isBranch
                      ? 'Son ${series.length} branş · başarı %'
                      : 'Son ${series.length} deneme',
                  style: const TextStyle(color: _muted, fontSize: 14),
                ),
                const SizedBox(height: AppSpacing.sm),
                CustomPaint(
                  size: const Size(double.infinity, 110),
                  painter: _SparklinePainter(series),
                ),
              ],
              const Spacer(),
              if (goal != null) ...[
                AppProgressBar(
                  value: total.net < 0 ? 0 : total.net,
                  max: goal,
                  label: 'Hedefe ilerleme',
                  trackColor: AppColors.darkTrack,
                  color: AppColors.accent,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  goal - total.net > 0
                      ? 'Hedef ${formatNet(goal)} net · ${formatNet(goal - total.net)} net kaldı'
                      : 'Hedef ${formatNet(goal)} net · Hedefe ulaştı',
                  style: const TextStyle(color: _muted, fontSize: 14),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
              Row(
                children: [
                  const Icon(
                    Icons.show_chart_rounded,
                    color: AppColors.accent,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Text(
                    appBrandName,
                    style: TextStyle(
                      color: AppColors.surface,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  _SparklinePainter(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final low = values.reduce(math.min);
    final high = values.reduce(math.max);
    final range = high - low == 0 ? 1.0 : high - low;
    Offset at(int i) => Offset(
      8 + (size.width - 16) * i / (values.length - 1),
      8 + (size.height - 16) * (1 - (values[i] - low) / range),
    );
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 5, Paint()..color = AppColors.accent);
    }
  }

  @override
  bool shouldRepaint(_SparklinePainter old) => old.values != values;
}
