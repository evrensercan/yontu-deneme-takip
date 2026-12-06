import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../data/app_repository.dart';
import '../design/theme.dart';
import '../features/hints/hints_controller.dart';
import '../features/profile/app_links_service.dart';
import '../features/profile/backup_file_service.dart';
import '../features/share/share_service.dart';
import 'brand.dart';
import 'intro_splash.dart';
import 'profile_controller.dart';
import 'router.dart';

class YksApp extends StatefulWidget {
  const YksApp({
    super.key,
    required this.repository,
    this.backupFiles = const FilePickerBackupFileService(),
    this.shareService = const SharePlusShareService(),
    this.appLinks = const UrlLauncherAppLinksService(),
    this.showIntro = false,
    this.hintsEnabled = false,
  });

  final AppRepository repository;
  final BackupFileService backupFiles;
  final ShareService shareService;
  final AppLinksService appLinks;

  /// Açılış animasyonu; yalnızca gerçek uygulamada açılır.
  final bool showIntro;

  /// Ekran ipuçları; yalnızca gerçek uygulamada açılır.
  final bool hintsEnabled;

  @override
  State<YksApp> createState() => _YksAppState();
}

class _YksAppState extends State<YksApp> {
  late final ProfileController _profileController = ProfileController(
    widget.repository,
  );
  late final GoRouter _router = buildAppRouter(_profileController);
  late final HintsController _hintsController = HintsController(
    widget.repository,
    enabled: widget.hintsEnabled,
  );

  @override
  void dispose() {
    _router.dispose();
    _hintsController.dispose();
    _profileController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppRepository>.value(value: widget.repository),
        Provider<BackupFileService>.value(value: widget.backupFiles),
        Provider<ShareService>.value(value: widget.shareService),
        Provider<AppLinksService>.value(value: widget.appLinks),
        ChangeNotifierProvider<ProfileController>.value(
          value: _profileController,
        ),
        ChangeNotifierProvider<HintsController>.value(value: _hintsController),
      ],
      child: MaterialApp.router(
        title: appBrandName,
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        routerConfig: _router,
        builder: widget.showIntro
            ? (context, child) => IntroSplash(child: child!)
            : null,
      ),
    );
  }
}
