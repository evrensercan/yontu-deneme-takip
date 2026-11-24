import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../data/app_repository.dart';
import '../../data/backup.dart';
import '../../design/components/app_button.dart';
import '../../design/components/confirm_dialog.dart';
import '../../design/tokens.dart';
import '../../shared/dates.dart';
import 'backup_file_service.dart';

void _showMessage(ScaffoldMessengerState messenger, String text) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// Yedek dosyasını kaydeder, başarılıysa son yedek tarihini yazar.
Future<void> runBackup(BuildContext context) async {
  final repo = context.read<AppRepository>();
  final files = context.read<BackupFileService>();
  final messenger = ScaffoldMessenger.of(context);
  final now = DateTime.now();
  try {
    final backup = await createBackup(repo, now.toIso8601String());
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(backup.toJson())));
    final saved = await files.save(
      'yks-yedek-${toLocalDateString(now)}.json',
      bytes,
    );
    if (!saved) return;
  } catch (_) {
    _showMessage(messenger, 'Yedek kaydedilemedi');
    return;
  }
  // Dosya kaydedildi; buradaki hatalar kullanıcıya "kaydedilemedi" dedirtmez.
  var skipped = 0;
  try {
    await repo.setSetting(settingLastBackupAt, now.toIso8601String());
    skipped = await repo.unreadableAttemptCount();
  } catch (_) {}
  _showMessage(
    messenger,
    skipped == 0
        ? 'Yedek kaydedildi'
        : 'Yedek kaydedildi. $skipped deneme okunamadı, yedeğe eklenmedi.',
  );
}

class BackupSection extends StatefulWidget {
  const BackupSection({super.key});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  bool _busy = false;

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _backup() async {
    setState(() => _busy = true);
    await runBackup(context);
    if (mounted) setState(() => _busy = false);
  }

  String _failureText(BackupFailure reason) => switch (reason) {
    BackupFailure.invalidJson => 'Dosya okunamadı. Geçerli bir yedek seç.',
    BackupFailure.wrongApp => 'Bu dosya bu uygulamanın yedeği değil.',
    BackupFailure.newerVersion =>
      'Bu yedek daha yeni bir sürümle alınmış. Uygulamayı güncelle.',
    BackupFailure.invalidData => 'Yedek dosyası bozuk, okunamadı.',
  };

  Future<void> _restore() async {
    setState(() => _busy = true);
    final repo = context.read<AppRepository>();
    final files = context.read<BackupFileService>();
    final router = GoRouter.of(context);
    try {
      final String? text;
      try {
        text = await files.open();
      } on FormatException {
        if (mounted) _message(_failureText(BackupFailure.invalidJson));
        return;
      }
      if (text == null || !mounted) return;
      switch (parseBackup(text)) {
        case BackupParseFailure(:final reason):
          _message(_failureText(reason));
        case BackupParseSuccess(:final backup, :final preview):
          final range = preview.firstDate == null
              ? 'Bu yedekte deneme yok.'
              : '${formatFullDate(preview.firstDate!)} - ${formatFullDate(preview.lastDate!)}';
          final unreadable = await repo.unreadableAttemptCount();
          if (!mounted) return;
          final ok = await showConfirmDialog(
            context,
            title: 'Yedek geri yüklensin mi?',
            body:
                '${preview.attemptCount} deneme\n$range\n\n'
                'Telefondaki profil, tüm denemeler ve yarım kalan girişler bu yedekle '
                'değiştirilecek. Emin değilsen önce "Yedek al" ile güncel '
                'verini sakla.'
                '${unreadable == 0 ? '' : '\n\nTelefonda okunamayan $unreadable deneme de silinecek.'}',
            confirmLabel: 'Geri yükle',
          );
          if (!ok) return;
          await restoreBackup(repo, backup);
          // Veri bir yedekten geldiği için hatırlatma hemen çıkmasın.
          try {
            await repo.setSetting(
              settingLastBackupAt,
              DateTime.now().toIso8601String(),
            );
          } catch (_) {}
          if (mounted) _message('Yedek geri yüklendi');
          router.go(AppRoutes.home);
      }
    } catch (_) {
      if (mounted) _message('Yedek geri yüklenemedi. Verilerin değişmedi.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        Text(
          'Veri yedeği',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Text(
          'Verilerin bu telefonda durur. Telefonun Google yedeklemesi açıksa '
          'uygulama verisi de otomatik yedeklenir. Uygulama silinirse ve '
          'otomatik yedek yoksa veriler de silinir, ara sıra yedek al.',
          style: TextStyle(color: AppColors.inkMuted),
        ),
        AppButton(
          label: 'Yedek al',
          icon: Icons.download_rounded,
          fullWidth: true,
          onPressed: _busy ? null : _backup,
        ),
        AppButton(
          label: 'Yedekten geri yükle',
          icon: Icons.upload_rounded,
          variant: AppButtonVariant.secondary,
          fullWidth: true,
          onPressed: _busy ? null : _restore,
        ),
      ],
    );
  }
}
