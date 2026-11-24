import 'package:flutter/material.dart';

import '../../catalog/catalog.dart';
import '../../design/components/app_card.dart';
import '../../design/components/net_number_field.dart';
import '../../design/tokens.dart';

const int maxNameLength = 30;

String? targetError(int value, ExamType exam, Track track) {
  final max = getMaxNet(exam, track);
  return value > max ? 'En fazla $max' : null;
}

bool isValidTarget(int value, ExamType exam, Track track) =>
    value >= 1 && value <= getMaxNet(exam, track);

class TrackSelector extends StatelessWidget {
  const TrackSelector({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final Track? value;
  final ValueChanged<Track> onChanged;

  static const _options = [
    (Track.say, 'Sayısal', 'Matematik + Fen'),
    (Track.ea, 'Eşit Ağırlık', 'Matematik + Edebiyat-Sosyal 1'),
    (Track.soz, 'Sözel', 'Edebiyat-Sosyal 1 + Sosyal 2'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        for (final (track, title, detail) in _options)
          Semantics(
            button: true,
            selected: value == track,
            inMutuallyExclusiveGroup: true,
            child: AppCard(
              color: value == track ? AppColors.primarySoft : null,
              onTap: () => onChanged(track),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          detail,
                          style: const TextStyle(
                            fontSize: 14,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    value == track
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: value == track ? AppColors.ink : AppColors.inkMuted,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class TargetFields extends StatelessWidget {
  const TargetFields({
    super.key,
    required this.track,
    required this.tyt,
    required this.ayt,
    required this.onTytChanged,
    required this.onAytChanged,
  });

  final Track track;
  final int tyt;
  final int ayt;
  final ValueChanged<int> onTytChanged;
  final ValueChanged<int> onAytChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.md,
      children: [
        Expanded(
          child: NetNumberField(
            key: const ValueKey('target-tyt'),
            label: 'TYT hedef net',
            value: tyt,
            max: getMaxNet(ExamType.tyt, null),
            error: targetError(tyt, ExamType.tyt, track),
            onChanged: onTytChanged,
          ),
        ),
        Expanded(
          child: NetNumberField(
            key: const ValueKey('target-ayt'),
            label: 'AYT hedef net',
            value: ayt,
            max: getMaxNet(ExamType.ayt, track),
            error: targetError(ayt, ExamType.ayt, track),
            onChanged: onAytChanged,
          ),
        ),
      ],
    );
  }
}
