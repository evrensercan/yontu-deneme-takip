import 'package:flutter/material.dart';

import 'components/app_bottom_nav.dart';
import 'components/app_button.dart';
import 'components/app_card.dart';
import 'components/app_progress_bar.dart';
import 'components/app_segmented_control.dart';
import 'components/confirm_dialog.dart';
import 'components/delta_badge.dart';
import 'components/empty_state_view.dart';
import 'components/net_number_field.dart';
import 'components/topic_counter_chip.dart';
import 'tokens.dart';

class DesignShowcasePage extends StatefulWidget {
  const DesignShowcasePage({super.key});

  @override
  State<DesignShowcasePage> createState() => _DesignShowcasePageState();
}

class _DesignShowcasePageState extends State<DesignShowcasePage> {
  String _exam = 'TYT';
  int _navIndex = 0;
  int _correct = 32;
  int _topicCount = 2;
  static const _topicLimit = 4;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        title: const Text('Tasarım Vitrini'),
      ),
      bottomNavigationBar: AppBottomNav(
        items: const [
          AppNavItem('Ana Sayfa', Icons.home_outlined, Icons.home_rounded),
          AppNavItem('Denemeler', Icons.history_rounded, Icons.history_rounded),
          AppNavItem('Analiz', Icons.insights_outlined, Icons.insights_rounded),
        ],
        currentIndex: _navIndex,
        onSelect: (index) => setState(() => _navIndex = index),
        onAdd: () => ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ekle butonu çalışıyor'))),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            _title('Butonlar'),
            AppButton(label: 'Kaydet', fullWidth: true, onPressed: () {}),
            AppButton(
              label: 'Düzenle',
              variant: AppButtonVariant.secondary,
              icon: Icons.edit_outlined,
              fullWidth: true,
              onPressed: () {},
            ),
            AppButton(
              label: 'Silme onayını dene',
              variant: AppButtonVariant.ghost,
              onPressed: () => showConfirmDialog(
                context,
                title: 'Deneme silinsin mi?',
                body: 'Bu yalnızca bir vitrin örneği.',
                confirmLabel: 'Sil',
              ),
            ),
            _title('Seçim'),
            AppSegmentedControl<String>(
              label: 'Sınav',
              options: const [
                SegmentOption('TYT', 'TYT'),
                SegmentOption('AYT', 'AYT'),
              ],
              value: _exam,
              onChanged: (value) => setState(() => _exam = value),
            ),
            _title('Net girişi'),
            AppCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: [
                  Expanded(
                    child: NetNumberField(
                      label: 'Doğru',
                      value: _correct,
                      max: 40,
                      error: _correct > 40 ? 'En fazla 40' : null,
                      onChanged: (value) => setState(() => _correct = value),
                    ),
                  ),
                  Expanded(
                    child: NetNumberField(
                      label: 'Yanlış',
                      value: 0,
                      max: 40,
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
            ),
            _title('Konu sayacı'),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                TopicCounterChip(
                  label: 'Paragraf',
                  count: _topicCount,
                  atLimit: _topicCount >= _topicLimit,
                  onIncrement: () => setState(() => _topicCount++),
                  onDecrement: () => setState(() => _topicCount--),
                ),
                TopicCounterChip(
                  label: 'Sözcükte Anlam',
                  count: 0,
                  atLimit: false,
                  onIncrement: () {},
                  onDecrement: () {},
                ),
              ],
            ),
            _title('Durum ve ilerleme'),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.md,
                children: const [
                  Wrap(
                    spacing: AppSpacing.lg,
                    children: [
                      DeltaBadge(value: 2.5),
                      DeltaBadge(value: -1.25),
                      DeltaBadge(value: null),
                    ],
                  ),
                  AppProgressBar(
                    value: 78.5,
                    max: 90,
                    label: 'Hedefe ilerleme',
                  ),
                ],
              ),
            ),
            _title('Boş durum'),
            const AppCard(
              child: EmptyStateView(
                icon: Icons.note_add_outlined,
                title: 'Henüz deneme yok',
                body: 'İlk denemeni ekleyince burada görünecek.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}
