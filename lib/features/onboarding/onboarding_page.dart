import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app/profile_controller.dart';
import '../../catalog/catalog.dart';
import '../../design/components/app_button.dart';
import '../../design/tokens.dart';
import '../../domain/models.dart';
import '../profile/profile_form_fields.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final TextEditingController _name = TextEditingController();
  int _step = 0;
  Track? _track;
  int _tyt = 0;
  int _ayt = 0;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _canContinue => switch (_step) {
    0 => _name.text.trim().isNotEmpty,
    1 => _track != null,
    _ =>
      !_saving &&
          isValidTarget(_tyt, ExamType.tyt, _track!) &&
          isValidTarget(_ayt, ExamType.ayt, _track!),
  };

  Future<void> _continue() async {
    if (_step < 2) {
      FocusScope.of(context).unfocus();
      setState(() => _step++);
      return;
    }
    setState(() => _saving = true);
    final now = DateTime.now().toIso8601String();
    try {
      await context.read<ProfileController>().save(
        Profile(
          id: 'me',
          name: _name.text.trim(),
          track: _track!,
          targets: {
            ExamType.tyt: _tyt.toDouble(),
            ExamType.ayt: _ayt.toDouble(),
          },
          createdAt: now,
          updatedAt: now,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Bilgiler kaydedilemedi')));
    }
  }

  void _back() => setState(() => _step--);

  @override
  Widget build(BuildContext context) {
    const titles = ['Adın ne?', 'Alanın hangisi?', 'Hedef netlerin'];
    const bodies = [
      'Sana uygulamada bu adla sesleneceğiz.',
      'AYT girişinde yalnızca kendi testlerini göreceksin.',
      'TYT ve AYT için ayrı hedef belirle. Sonra değiştirebilirsin.',
    ];

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.bg,
          surfaceTintColor: Colors.transparent,
          automaticallyImplyLeading: false,
          leading: _step == 0
              ? null
              : IconButton(
                  tooltip: 'Geri',
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: _back,
                ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                spacing: AppSpacing.xs,
                children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= _step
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
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  children: [
                    Text(
                      titles[_step],
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      bodies[_step],
                      style: const TextStyle(color: AppColors.inkMuted),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    switch (_step) {
                      0 => _nameField(),
                      1 => TrackSelector(
                        value: _track,
                        onChanged: (value) => setState(() => _track = value),
                      ),
                      _ => TargetFields(
                        track: _track!,
                        tyt: _tyt,
                        ayt: _ayt,
                        onTytChanged: (value) => setState(() => _tyt = value),
                        onAytChanged: (value) => setState(() => _ayt = value),
                      ),
                    },
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: AppButton(
                  label: _step == 2 ? 'Başla' : 'Devam',
                  fullWidth: true,
                  onPressed: _canContinue ? _continue : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameField() {
    return KeyedSubtree(
      key: const ValueKey('onboarding-name'),
      child: TextField(
        controller: _name,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        textInputAction: TextInputAction.done,
        inputFormatters: [LengthLimitingTextInputFormatter(maxNameLength)],
        decoration: InputDecoration(
          hintText: 'Adın',
          filled: true,
          fillColor: AppColors.surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            borderSide: const BorderSide(color: AppColors.line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
            borderSide: const BorderSide(color: AppColors.ink, width: 2),
          ),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }
}
