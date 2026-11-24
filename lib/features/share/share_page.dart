import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../../app/profile_controller.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import 'share_card.dart';
import 'share_service.dart';

class SharePage extends StatefulWidget {
  const SharePage({super.key, required this.attemptId});

  final String attemptId;

  @override
  State<SharePage> createState() => _SharePageState();
}

class _SharePageState extends State<SharePage> {
  late final Stream<List<Attempt>> _stream = context
      .read<AppRepository>()
      .watchAttempts();
  final GlobalKey _boundary = GlobalKey();
  bool _showName = false;
  bool _busy = false;

  Future<void> _share(Attempt attempt) async {
    final service = context.read<ShareService>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final boundary =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await service.shareImage(
        data!.buffer.asUint8List(),
        'deneme-takip-${attempt.date}.png',
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Görsel paylaşılamadı')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>().profile;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Paylaş'),
      ),
      body: StreamBuilder<List<Attempt>>(
        stream: _stream,
        builder: (context, snapshot) {
          final all = snapshot.data;
          if (all == null) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.ink),
            );
          }
          final matches = all.where((a) => a.id == widget.attemptId);
          if (matches.isEmpty) {
            return const Center(
              child: EmptyStateView(
                icon: Icons.search_off_rounded,
                title: 'Deneme bulunamadı',
                body: 'Bu deneme silinmiş olabilir.',
              ),
            );
          }
          final attempt = matches.first;
          return SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: FittedBox(
                      child: RepaintBoundary(
                        key: _boundary,
                        // Görsel sabit tuvaldir, telefonun yazı ölçeği etkilemez.
                        child: MediaQuery.withNoTextScaling(
                          child: ShareCard(
                            attempt: attempt,
                            allAttempts: all,
                            target: profile?.targets[attempt.exam],
                            name: _showName ? profile?.name : null,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    spacing: AppSpacing.sm,
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Adımı göster'),
                        value: _showName,
                        activeThumbColor: AppColors.ink,
                        onChanged: (value) => setState(() => _showName = value),
                      ),
                      AppButton(
                        label: 'Paylaş',
                        icon: Icons.ios_share_rounded,
                        fullWidth: true,
                        onPressed: _busy ? null : () => _share(attempt),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
