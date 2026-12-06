import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/app_repository.dart';

enum HintId { homeAdd, attemptsFilters, analysisChips, entryReasons }

const Map<HintId, String> hintMessages = {
  HintId.homeAdd: 'Deneme sonucunu buradan ekle.',
  HintId.attemptsFilters: 'Denemelerini türe göre süz ya da takvimde gör.',
  HintId.analysisChips: 'Ders seç, hangi konularda fire verdiğini gör.',
  HintId.entryReasons:
      'Hatanın sebebini seçmek isteğe bağlı ama analizi güçlendirir.',
};

const String settingHintsOff = 'hintsOff';
String hintSettingKey(HintId id) => 'hint.${id.name}';

/// Hangi ipucunun görüldüğünü ayarlar tablosunda tutar.
class HintsController extends ChangeNotifier {
  HintsController(this._repository, {required this.enabled}) {
    if (enabled) {
      _subscription = _repository.watchSettings().listen((settings) {
        _settings = settings;
        notifyListeners();
      }, onError: (Object _) {});
    }
  }

  final AppRepository _repository;
  final bool enabled;
  StreamSubscription<Map<String, String>>? _subscription;
  Map<String, String>? _settings;
  final Map<HintId, Object> _owners = {};

  bool shouldShow(HintId id) {
    final settings = _settings;
    if (!enabled || settings == null) return false;
    if (settings[settingHintsOff] == '1') return false;
    return settings[hintSettingKey(id)] != 'seen';
  }

  /// Aynı ipucunu taşıyan birden çok öğe varsa yalnızca ilki gösterir.
  bool claim(HintId id, Object owner) =>
      identical(_owners.putIfAbsent(id, () => owner), owner);

  void release(HintId id, Object owner) {
    if (identical(_owners[id], owner)) _owners.remove(id);
  }

  Future<void> dismiss(HintId id) =>
      _repository.setSetting(hintSettingKey(id), 'seen');

  Future<void> disableAll() => _repository.setSetting(settingHintsOff, '1');

  Future<void> resetAll() async {
    await _repository.setSetting(settingHintsOff, '0');
    for (final id in HintId.values) {
      await _repository.setSetting(hintSettingKey(id), 'new');
    }
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
