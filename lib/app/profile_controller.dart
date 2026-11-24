import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/app_repository.dart';
import '../domain/models.dart';

class ProfileController extends ChangeNotifier {
  ProfileController(this._repository) {
    _subscription = _repository.watchProfile().listen(
      _onProfile,
      onError: _onError,
    );
  }

  final AppRepository _repository;
  late final StreamSubscription<Profile?> _subscription;

  Profile? _profile;
  bool _loading = true;
  bool _hasError = false;

  Profile? get profile => _profile;
  bool get loading => _loading;
  bool get hasError => _hasError;

  Future<void> save(Profile profile) => _repository.saveProfile(profile);

  void _onProfile(Profile? profile) {
    _profile = profile;
    _loading = false;
    _hasError = false;
    notifyListeners();
  }

  void _onError(Object error, StackTrace stackTrace) {
    _loading = false;
    _hasError = true;
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}
