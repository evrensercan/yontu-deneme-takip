import 'package:flutter/material.dart';

import '../tokens.dart';

class SegmentOption<T> {
  const SegmentOption(this.value, this.label);

  final T value;
  final String label;
}

/// Hap şeklinde seçici; seçili parça açık zeminle öne çıkar.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = true,
  });

  final String label;
  final List<SegmentOption<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// false iken parçalar içeriğe göre boyutlanır (başlıktaki küçük anahtar).
  final bool expand;

  static const double _trackHeight = 40;
  static const double _inset = 3;
  static final BorderRadius _pill = BorderRadius.circular(999);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: label,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Görsel iz 40 dp; dokunma alanı 48 dp kalır.
          Positioned.fill(
            child: Center(
              child: Container(
                height: _trackHeight,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: _pill,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              children: [
                for (final option in options)
                  expand ? Expanded(child: _segment(option)) : _segment(option),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _segment(SegmentOption<T> option) {
    final selected = option.value == value;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: option.label,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: _pill,
        onTap: () => onChanged(option.value),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          child: Center(
            widthFactor: 1,
            child: Material(
              color: selected ? AppColors.surface : Colors.transparent,
              shape: StadiumBorder(
                side: selected
                    ? const BorderSide(color: AppColors.primary)
                    : BorderSide.none,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: _trackHeight - 2 * _inset,
                  minWidth: expand ? double.infinity : 0,
                ),
                child: Center(
                  widthFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: selected ? AppColors.primary : AppColors.ink,
                        fontSize: 15,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
