import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:flutter/material.dart';

class SettingsController extends ChangeNotifier {
  SettingsController() {
    _initFromSharedPreferences();
  }

  late bool _requireLongPressForQuickScore;

  /// When `true`, quick score starts after a long press (~300ms).
  /// When `false`, a direct tap starts pending quick score (+baseStep),
  /// while long press still enables vertical scrubbing.
  bool get requireLongPressForQuickScore => _requireLongPressForQuickScore;

  void _initFromSharedPreferences() {
    _requireLongPressForQuickScore = AppData.sharedPreferences
            .getBool(PreferenceKeys.requireLongPressForQuickScoreKey) ??
        false;
  }

  Future<void> setRequireLongPressForQuickScore(bool value) async {
    if (_requireLongPressForQuickScore == value) return;
    _requireLongPressForQuickScore = value;
    await AppData.sharedPreferences
        .setBool(PreferenceKeys.requireLongPressForQuickScoreKey, value);
    notifyListeners();
  }
}
