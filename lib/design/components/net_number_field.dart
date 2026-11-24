import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../tokens.dart';

class NetNumberField extends StatefulWidget {
  const NetNumberField({
    super.key,
    required this.label,
    required this.value,
    required this.max,
    this.error,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int max;
  final String? error;
  final ValueChanged<int> onChanged;

  @override
  State<NetNumberField> createState() => _NetNumberFieldState();
}

class _NetNumberFieldState extends State<NetNumberField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value == 0 ? '' : '${widget.value}',
  );

  @override
  void didUpdateWidget(NetNumberField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final current = int.tryParse(_controller.text) ?? 0;
    if (current != widget.value) {
      _controller.text = widget.value == 0 ? '' : '${widget.value}';
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.error != null;
    final borderColor = hasError ? AppColors.down : AppColors.line;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.control),
      borderSide: BorderSide(color: color, width: width),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          widget.label,
          style: const TextStyle(fontSize: 13, color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          textAlign: TextAlign.center,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(3),
          ],
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: '0',
            filled: true,
            fillColor: AppColors.bg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            enabledBorder: border(borderColor, 1),
            focusedBorder: border(hasError ? AppColors.down : AppColors.ink, 2),
          ),
          onChanged: (text) => widget.onChanged(int.tryParse(text) ?? 0),
        ),
        if (hasError) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            widget.error!,
            style: const TextStyle(fontSize: 13, color: AppColors.down),
          ),
        ],
      ],
    );
  }
}
