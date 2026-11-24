import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/app_shell.dart';
import '../../app/profile_controller.dart';
import '../../catalog/catalog.dart';
import '../../catalog/exam_calendar.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/app_card.dart';
import '../../design/components/app_progress_bar.dart';
import '../../design/components/delta_badge.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/tokens.dart';
import '../../domain/analytics.dart';
import '../../domain/backup_reminder.dart';
import '../../domain/compare.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../domain/streak.dart';
import '../../shared/dates.dart';
import '../../shared/format.dart';
import '../attempts/attempt_card.dart';
import '../profile/backup_section.dart';

const Color _onInkMuted = AppColors.onDarkMuted;

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final Stream<List<Attempt>> _stream = context
      .read<AppRepository>()
      .watchAttempts();
  late final Stream<Map<String, String>> _settings = context
      .read<AppRepository>()
      .watchSettings();
  bool _backingUp = false;

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>().profile;
    return StreamBuilder<Map<String, String>>(
      stream: _settings,
      builder: (context, settingsSnapshot) => StreamBuilder<List<Attempt>>(
        stream: _stream,
        builder: (context, snapshot) =>
            _page(profile, snapshot, settingsSnapshot.data),
      ),
    );
  }

  Widget _page(
    Profile? profile,
    AsyncSnapshot<List<Attempt>> snapshot,
    Map<String, String>? settings,
  ) {
    final all = snapshot.data;
    final lastBackupAt = settings?[settingLastBackupAt];
    final remind =
        all != null &&
        settings != null &&
        shouldRemindBackup(
          attempts: all,
          lastBackupAt: lastBackupAt,
          dismissedAt: settings[settingBackupReminderDismissedAt],
          now: DateTime.now(),
        );
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _header(profile?.name ?? ''),
        const SizedBox(height: AppSpacing.lg),
        if (remind) ...[
          _backupReminder(lastBackupAt),
          const SizedBox(height: AppSpacing.md),
        ],
        if (snapshot.hasError)
          const AppCard(
            child: EmptyStateView(
              icon: Icons.error_outline_rounded,
              title: 'Denemeler açılamadı',
              body: 'Uygulamayı kapatıp yeniden açmayı dene.',
            ),
          )
        else if (all == null)
          const Center(child: CircularProgressIndicator(color: AppColors.ink))
        else if (all.isEmpty)
          AppCard(
            child: EmptyStateView(
              icon: Icons.note_add_outlined,
              title: 'İlk denemeni ekle',
              body: 'Netlerini girince gelişimin burada başlayacak.',
              action: AppButton(
                label: 'Deneme ekle',
                icon: Icons.add_rounded,
                onPressed: () => openEntryFlow(context),
              ),
            ),
          )
        else
          ..._content(all, profile),
      ],
    );
  }

  Widget _backupReminder(String? lastBackupAt) {
    final last = DateTime.tryParse(lastBackupAt ?? '');
    final title = last == null
        ? 'Henüz yedek almadın'
        : 'Son yedeğin ${DateTime.now().difference(last).inDays} gün önce';
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_off_rounded, color: AppColors.down),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(
                tooltip: 'Hatırlatmayı kapat',
                icon: const Icon(Icons.close_rounded),
                onPressed: () => context.read<AppRepository>().setSetting(
                  settingBackupReminderDismissedAt,
                  DateTime.now().toIso8601String(),
                ),
              ),
            ],
          ),
          const Text(
            'Telefon değişir ya da uygulama silinirse denemelerin kaybolmasın.',
            style: TextStyle(color: AppColors.inkMuted),
          ),
          AppButton(
            label: 'Yedek al',
            icon: Icons.download_rounded,
            fullWidth: true,
            onPressed: _backingUp
                ? null
                : () async {
                    setState(() => _backingUp = true);
                    await runBackup(context);
                    if (mounted) setState(() => _backingUp = false);
                  },
          ),
        ],
      ),
    );
  }

  Widget _header(String name) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Merhaba, $name',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              countdownText(toLocalDateString(DateTime.now())) ??
                  'Bugün bir adım daha.',
              style: const TextStyle(
                color: AppColors.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      IconButton.outlined(
        tooltip: 'Profil',
        onPressed: () => context.push(AppRoutes.profile),
        icon: const Icon(Icons.person_outline_rounded),
        style: IconButton.styleFrom(
          foregroundColor: AppColors.ink,
          side: const BorderSide(color: AppColors.line),
          minimumSize: const Size(48, 48),
        ),
      ),
    ],
  );

  List<Widget> _content(List<Attempt> all, Profile? profile) {
    final general = all.where((a) => a.kind == AttemptKind.general);
    final hero = general.isNotEmpty ? general.first : all.first;
    final recentSameExam = all
        .where((a) => a.exam == hero.exam)
        .take(5)
        .toList();
    final priorities = rankTopicPriorities(recentSameExam, limit: 1);
    final streak = weeklyStreak([
      for (final a in all) a.date,
    ], toLocalDateString(DateTime.now()));
    return [
      _heroCard(hero, all, profile),
      const SizedBox(height: AppSpacing.md),
      if (priorities.isNotEmpty) ...[
        _priorityCard(priorities.single),
        const SizedBox(height: AppSpacing.md),
      ],
      if (streak > 0) ...[
        AppCard(
          child: Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: AppColors.down,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  streak == 1
                      ? 'Bu seriye başladın, haftalık denemeni sürdür'
                      : '$streak haftadır düzenli deneme çözüyorsun',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
      ],
      Row(
        children: [
          Expanded(
            child: Text(
              'Son denemeler',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          TextButton(
            onPressed: () => context.go(AppRoutes.attempts),
            style: TextButton.styleFrom(foregroundColor: AppColors.ink),
            child: const Text('Tümü'),
          ),
        ],
      ),
      for (final attempt in all.take(3)) ...[
        AttemptCard(attempt: attempt, allAttempts: all),
        const SizedBox(height: AppSpacing.sm),
      ],
    ];
  }

  Widget _heroCard(Attempt hero, List<Attempt> all, Profile? profile) {
    final total = summarizeAttempt(hero).total;
    final delta = compareAttempts(hero, findPrevious(hero, all)).totalDelta;
    final isBranch = hero.kind == AttemptKind.branch;
    final examName = hero.exam == ExamType.tyt ? 'TYT' : 'AYT';
    final title = isBranch
        ? 'Son branş · $examName ${getSubjectName(hero.results.single.subjectId)}'
        : 'Son deneme · $examName';
    final target = isBranch ? null : profile?.targets[hero.exam];
    final rate = (successRate(total.net, total.questionCount) * 100).round();

    return AppCard(
      color: AppColors.primary,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$title · ${formatDayMonth(hero.date)}',
            style: const TextStyle(color: _onInkMuted),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: FittedBox(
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
                          fontSize: 44,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      const Text('net', style: TextStyle(color: _onInkMuted)),
                    ],
                  ),
                ),
              ),
              if (delta != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DeltaBadge(value: delta),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (target != null) ...[
            AppProgressBar(
              value: total.net < 0 ? 0 : total.net,
              max: target,
              label: 'Hedefe ilerleme',
              trackColor: AppColors.darkTrack,
              color: AppColors.accent,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              target - total.net > 0
                  ? 'Hedef ${formatNet(target)} net · ${formatNet(target - total.net)} net kaldı'
                  : 'Hedef ${formatNet(target)} net · Hedefe ulaştın',
              style: const TextStyle(color: _onInkMuted, fontSize: 15),
            ),
          ] else
            Text(
              '${total.questionCount} soruda %$rate başarı',
              style: const TextStyle(color: _onInkMuted, fontSize: 15),
            ),
        ],
      ),
    );
  }

  Widget _priorityCard(TopicPriority priority) => AppCard(
    color: AppColors.primarySoft,
    onTap: () => context.go(AppRoutes.analysis),
    child: Row(
      children: [
        const Icon(Icons.flag_rounded, color: AppColors.ink),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bu haftanın önceliği',
                style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
              ),
              Text(
                priority.name,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${getSubjectName(priority.subjectId)} · ${priority.attemptCount} denemede ${priority.total} hata',
                style: const TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
        const Icon(Icons.chevron_right_rounded, color: AppColors.ink),
      ],
    ),
  );
}
