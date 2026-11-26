import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/profile_controller.dart';
import '../../data/app_repository.dart';
import '../../design/components/app_button.dart';
import '../../design/components/confirm_dialog.dart';
import '../../design/components/empty_state_view.dart';
import '../../design/components/net_info.dart';
import '../../design/tokens.dart';
import '../../domain/compare.dart';
import '../../domain/models.dart';
import '../../domain/net.dart';
import '../../domain/validation.dart';
import '../../shared/format.dart';
import 'attempt_draft_controller.dart';
import 'result_summary.dart';
import 'step_info.dart';
import 'step_nets.dart';
import 'step_topics.dart';

class EntryFlowPage extends StatefulWidget {
  const EntryFlowPage({super.key, this.editAttemptId});

  final String? editAttemptId;

  @override
  State<EntryFlowPage> createState() => _EntryFlowPageState();
}

class _EntryFlowPageState extends State<EntryFlowPage>
    with WidgetsBindingObserver {
  late final AttemptDraftController _controller;
  bool _ready = false;
  bool _saving = false;
  Attempt? _saved;
  AttemptComparison? _comparison;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = AttemptDraftController(context.read<AppRepository>())
      ..addListener(_onChanged);
    final profile = context.read<ProfileController>().profile!;
    unawaited(
      _controller.open(profile, editAttemptId: widget.editAttemptId).then((_) {
        if (mounted) setState(() => _ready = true);
      }),
    );
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      unawaited(_controller.flush());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_onChanged);
    _controller.dispose();
    super.dispose();
  }

  int get _step => _controller.draft?.step ?? 1;

  bool get _canContinue {
    final attempt = _controller.attempt;
    final issues = validateAttempt(_controller.attemptForSave);
    if (_step == 1) {
      return !issues.any((i) => i.code == IssueCode.invalidBranch);
    }
    if (_step == 2) {
      final hasValue = attempt.results.any((r) => r.correct > 0 || r.wrong > 0);
      return hasValue &&
          !issues.any(
            (i) =>
                i.code == IssueCode.overLimit || i.code == IssueCode.negative,
          );
    }
    return !_saving && issues.isEmpty;
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step < 3) {
      _controller.setStep(_step + 1);
      return;
    }
    setState(() => _saving = true);
    final repo = context.read<AppRepository>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await _controller.save();
      final attempts = await repo.listAttempts();
      if (!mounted) return;
      setState(() {
        _saved = saved;
        _comparison = compareAttempts(saved, findPrevious(saved, attempts));
      });
    } on AttemptValidationException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Girilen değerleri kontrol et')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Deneme kaydedilemedi')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _back() async {
    if (_saved != null) {
      Navigator.of(context).pop();
      return;
    }
    if (_ready && _controller.draft != null && _step > 1) {
      _controller.setStep(_step - 1);
      return;
    }
    if (_ready && _controller.draft != null && _controller.hasEntries) {
      await _controller.flush();
      if (!mounted) return;
      final leave = await showConfirmDialog(
        context,
        title: 'Çıkılsın mı?',
        body: _controller.isEditing
            ? 'Yaptığın değişiklikler kaydedilmeyecek.'
            : 'Yarım denemen saklandı, sonra devam edebilirsin.',
        confirmLabel: 'Çık',
      );
      if (!leave || !mounted) return;
      if (_controller.isEditing) {
        await _controller.abandonEdit();
        if (!mounted) return;
      }
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_ready && _controller.notFound) {
      return Scaffold(
        appBar: AppBar(backgroundColor: AppColors.bg),
        body: const Center(
          child: EmptyStateView(
            icon: Icons.search_off_rounded,
            title: 'Deneme bulunamadı',
            body: 'Bu deneme silinmiş olabilir.',
          ),
        ),
      );
    }
    if (!_ready) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.ink)),
      );
    }

    final saved = _saved;
    const titles = ['Deneme bilgisi', 'Netler', 'Hata yaptığın konular'];
    final title = saved != null ? 'Sonuç' : titles[_step - 1];
    final isFirst = saved != null || _step == 1;

    return PopScope(
      canPop: saved != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          surfaceTintColor: Colors.transparent,
          leading: IconButton(
            tooltip: isFirst ? 'Kapat' : 'Geri',
            icon: Icon(
              isFirst ? Icons.close_rounded : Icons.arrow_back_rounded,
            ),
            onPressed: _back,
          ),
          title: Text(title),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  for (var i = 1; i <= 3; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= _step || saved != null
                              ? AppColors.primary
                              : AppColors.line,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        body: saved != null
            ? ResultSummary(
                attempt: saved,
                comparison: _comparison!,
                onDone: (tab) => Navigator.of(context).pop(tab),
              )
            : Column(
                children: [
                  Expanded(
                    child: switch (_step) {
                      1 => StepInfo(controller: _controller),
                      2 => StepNets(controller: _controller),
                      _ => StepTopics(controller: _controller),
                    },
                  ),
                  _bottomBar(),
                ],
              ),
      ),
    );
  }

  Widget _bottomBar() {
    final total = summarizeAttempt(_controller.attempt).total;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              if (_step > 1)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Net',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.inkMuted,
                          ),
                        ),
                        Text(
                          formatNet(total.net),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const NetInfoButton(),
                  ],
                ),
              Expanded(
                child: AppButton(
                  label: _step == 3 ? 'Kaydet' : 'Devam',
                  fullWidth: true,
                  onPressed: _canContinue ? _next : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
