import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/profile_controller.dart';
import '../../catalog/catalog.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/confirm_dialog.dart';
import '../../design/components/net_info.dart';
import '../../design/design_showcase_page.dart';
import '../../design/tokens.dart';
import '../../dev/demo_data.dart';
import '../../domain/models.dart';
import '../hints/hints_controller.dart';
import 'app_links_service.dart';
import 'backup_section.dart';
import 'profile_form_fields.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final Profile _initial = context.read<ProfileController>().profile!;
  late final TextEditingController _name = TextEditingController(
    text: _initial.name,
  );
  late Track _track = _initial.track;
  late int _tyt = _initial.targets[ExamType.tyt]!.round();
  late int _ayt = _initial.targets[ExamType.ayt]!.round();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canSave =>
      !_saving &&
      _name.text.trim().isNotEmpty &&
      isValidTarget(_tyt, ExamType.tyt, _track) &&
      isValidTarget(_ayt, ExamType.ayt, _track);

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    final controller = context.read<ProfileController>();
    final messenger = ScaffoldMessenger.of(context);
    final current = controller.profile ?? _initial;
    var message = 'Kaydedildi';
    try {
      await controller.save(
        current.copyWith(
          name: _name.text.trim(),
          track: _track,
          targets: {
            ExamType.tyt: _tyt.toDouble(),
            ExamType.ayt: _ayt.toDouble(),
          },
          updatedAt: DateTime.now().toIso8601String(),
        ),
      );
    } catch (_) {
      message = 'Bilgiler kaydedilemedi';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _saving = false);
  }

  Future<void> _loadDemo() async {
    final repo = context.read<AppRepository>();
    final profile = context.read<ProfileController>().profile;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showConfirmDialog(
      context,
      title: 'Örnek veri yüklensin mi?',
      body:
          'Mevcut tüm denemeler silinip yerine 6 aylık örnek veri yüklenecek.',
      confirmLabel: 'Yükle',
    );
    if (!ok) return;
    var message = 'Örnek veri yüklendi';
    try {
      await repo.replaceAll(
        // Örnek veri SAY alanına göre üretildiği için alan zorlanır.
        (profile ?? demoProfile).copyWith(track: Track.say),
        buildDemoAttempts(today: DateTime.now()),
      );
    } catch (_) {
      message = 'Örnek veri yüklenemedi';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final savedTrack = context.select<ProfileController, Track>(
      (controller) => controller.profile?.track ?? _initial.track,
    );
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        title: const Text('Profil'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _sectionTitle('Adın'),
            KeyedSubtree(
              key: const ValueKey('profile-name'),
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(maxNameLength),
                ],
                decoration: InputDecoration(
                  filled: true,
                  fillColor: AppColors.surface,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    borderSide: const BorderSide(color: AppColors.line),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    borderSide: const BorderSide(
                      color: AppColors.ink,
                      width: 2,
                    ),
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _sectionTitle('Hedef netlerin'),
            AppCard(
              child: TargetFields(
                track: _track,
                tyt: _tyt,
                ayt: _ayt,
                onTytChanged: (value) => setState(() => _tyt = value),
                onAytChanged: (value) => setState(() => _ayt = value),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _sectionTitle('Alanın'),
            TrackSelector(
              value: _track,
              onChanged: (value) => setState(() => _track = value),
            ),
            if (_track != savedTrack) ...[
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Eski denemelerin korunur. AYT grafiğin yeni alanına göre gösterilir.',
                style: TextStyle(color: AppColors.inkMuted),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            AppButton(
              label: 'Kaydet',
              fullWidth: true,
              onPressed: _canSave ? _save : null,
            ),
            const SizedBox(height: AppSpacing.xl),
            const BackupSection(),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Net nasıl hesaplanır?',
              icon: Icons.info_outline_rounded,
              variant: AppButtonVariant.ghost,
              fullWidth: true,
              onPressed: () => showNetInfo(context),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Uygulamayı paylaş',
              icon: Icons.share_outlined,
              variant: AppButtonVariant.ghost,
              fullWidth: true,
              onPressed: () => context.read<AppLinksService>().shareApp(),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Puan ver',
              icon: Icons.star_outline_rounded,
              variant: AppButtonVariant.ghost,
              fullWidth: true,
              onPressed: _openStore,
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'İpuçlarını yeniden göster',
              icon: Icons.lightbulb_outline_rounded,
              variant: AppButtonVariant.ghost,
              fullWidth: true,
              onPressed: _resetHints,
            ),
            if (kDebugMode) ...[
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Tasarım vitrinini aç',
                icon: Icons.palette_outlined,
                variant: AppButtonVariant.ghost,
                fullWidth: true,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DesignShowcasePage(),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Örnek veri yükle',
                icon: Icons.science_outlined,
                variant: AppButtonVariant.ghost,
                fullWidth: true,
                onPressed: _loadDemo,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _resetHints() async {
    await context.read<HintsController>().resetAll();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('İpuçları yeniden gösterilecek')),
      );
  }

  Future<void> _openStore() async {
    final opened = await context.read<AppLinksService>().openStorePage();
    if (opened || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Bağlantı açılamadı')));
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}
