import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/error_view.dart';
import 'data/app_database.dart';
import 'data/app_repository.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (kReleaseMode) {
    ErrorWidget.builder = (_) => const AppErrorView();
  }
  runApp(
    YksApp(
      repository: AppRepository(AppDatabase.open()),
      showIntro: true,
      hintsEnabled: true,
    ),
  );
}
