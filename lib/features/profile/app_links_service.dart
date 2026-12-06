import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

const String playStoreWebUrl =
    'https://play.google.com/store/apps/details?id=com.yontu.app';
const String playStoreMarketUrl = 'market://details?id=com.yontu.app';

abstract class AppLinksService {
  Future<void> shareApp();

  /// Play Store sayfasını açar; açılamazsa `false` döner.
  Future<bool> openStorePage();
}

class UrlLauncherAppLinksService implements AppLinksService {
  const UrlLauncherAppLinksService();

  @override
  Future<void> shareApp() async {
    await SharePlus.instance.share(
      ShareParams(
        text: 'Deneme sonuçlarımı Yontu ile takip ediyorum: $playStoreWebUrl',
      ),
    );
  }

  @override
  Future<bool> openStorePage() async {
    if (await _launch(playStoreMarketUrl)) return true;
    return _launch(playStoreWebUrl);
  }

  Future<bool> _launch(String url) async {
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
