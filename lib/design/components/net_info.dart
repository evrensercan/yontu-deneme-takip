import 'package:flutter/material.dart';

import '../tokens.dart';

const String netFormulaText =
    'Net = Doğru − Yanlış ÷ 4\n\n'
    'Her 4 yanlış 1 doğruyu götürür. Boş bırakılan soru neti etkilemez.\n\n'
    'Örnek: 30 doğru, 8 yanlış → 30 − 2 = 28 net';

Future<void> showNetInfo(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Net nasıl hesaplanır?'),
    content: const Text(netFormulaText),
    actions: [
      TextButton(
        style: TextButton.styleFrom(foregroundColor: AppColors.ink),
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Tamam'),
      ),
    ],
  ),
);

class NetInfoButton extends StatelessWidget {
  const NetInfoButton({super.key, this.color = AppColors.inkMuted});

  final Color color;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Net nasıl hesaplanır?',
    icon: Icon(Icons.info_outline_rounded, color: color, size: 20),
    onPressed: () => showNetInfo(context),
  );
}
