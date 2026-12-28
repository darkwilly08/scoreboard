import 'package:anotador/constants/const_variables.dart';
import 'package:anotador/utils/app_data.dart';
import 'package:flutter/material.dart';

class SettingsController extends ChangeNotifier {
  SettingsController() {
    _initFromSharedPreferences();
  }

  late bool _requireLongPressForQuickScore;
  late bool _showRoundDeltas;

  /// When `true`, quick score starts after a long press (~300ms).
  /// When `false`, a direct tap starts pending quick score (+baseStep),
  /// while long press still enables vertical scrubbing.
  bool get requireLongPressForQuickScore => _requireLongPressForQuickScore;

  /// When `true`, cumulative scoreboard columns show the per-round delta
  /// (`+xxx` / `-xxx`) above each achieved score starting from the second round.
  bool get showRoundDeltas => _showRoundDeltas;

  void _initFromSharedPreferences() {
    _requireLongPressForQuickScore = AppData.sharedPreferences
            .getBool(PreferenceKeys.requireLongPressForQuickScoreKey) ??
        false;
    _showRoundDeltas = AppData.sharedPreferences
            .getBool(PreferenceKeys.showRoundDeltasKey) ??
        true;
  }

  Future<void> setRequireLongPressForQuickScore(bool value) async {
    if (_requireLongPressForQuickScore == value) return;
    _requireLongPressForQuickScore = value;
    await AppData.sharedPreferences
        .setBool(PreferenceKeys.requireLongPressForQuickScoreKey, value);
    notifyListeners();
  }

  Future<void> setShowRoundDeltas(bool value) async {
    if (_showRoundDeltas == value) return;
    _showRoundDeltas = value;
    await AppData.sharedPreferences
        .setBool(PreferenceKeys.showRoundDeltasKey, value);
    notifyListeners();
  }
}
