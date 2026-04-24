import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';

class SettingsState {
  final double fontSize;
  final bool isDarkMode;
  final bool highContrast;
  final String userName;
  final List<String> alertKeywords;
  final int recordDurationMinutes;
  final bool vibrationEnabled;
  final bool onboardingCompleted;
  final String whisperModelName;
  final String customModelUrl;

  const SettingsState({
    this.fontSize = AppConstants.fontSizeDefault,
    this.isDarkMode = true,
    this.highContrast = false,
    this.userName = '',
    this.alertKeywords = const [],
    this.recordDurationMinutes = AppConstants.recordDurationNone,
    this.vibrationEnabled = true,
    this.onboardingCompleted = false,
    this.whisperModelName = AppConstants.whisperModelDefault,
    this.customModelUrl = AppConstants.defaultCustomModelUrl,
  });

  Duration get recordDuration {
    if (recordDurationMinutes == 0) return Duration.zero;
    return Duration(minutes: recordDurationMinutes);
  }

  SettingsState copyWith({
    double? fontSize,
    bool? isDarkMode,
    bool? highContrast,
    String? userName,
    List<String>? alertKeywords,
    int? recordDurationMinutes,
    bool? vibrationEnabled,
    bool? onboardingCompleted,
    String? whisperModelName,
    String? customModelUrl,
  }) {
    return SettingsState(
      fontSize: fontSize ?? this.fontSize,
      isDarkMode: isDarkMode ?? this.isDarkMode,
      highContrast: highContrast ?? this.highContrast,
      userName: userName ?? this.userName,
      alertKeywords: alertKeywords ?? this.alertKeywords,
      recordDurationMinutes:
          recordDurationMinutes ?? this.recordDurationMinutes,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      whisperModelName: whisperModelName ?? this.whisperModelName,
      customModelUrl: customModelUrl ?? this.customModelUrl,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() {
    _loadSettings();
    return const SettingsState();
  }

  Future<void> _loadSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = SettingsState(
        fontSize: prefs.getDouble(AppConstants.prefFontSize) ??
            AppConstants.fontSizeDefault,
        isDarkMode: prefs.getBool(AppConstants.prefDarkMode) ?? true,
        highContrast: prefs.getBool(AppConstants.prefHighContrast) ?? false,
        userName: prefs.getString(AppConstants.prefUserName) ?? '',
        alertKeywords: prefs.getStringList(AppConstants.prefAlertKeywords) ??
            AppConstants.defaultAlertKeywords,
        recordDurationMinutes: prefs.getInt(AppConstants.prefRecordDuration) ??
            AppConstants.recordDurationNone,
        vibrationEnabled:
            prefs.getBool(AppConstants.prefVibrationEnabled) ?? true,
        onboardingCompleted:
            prefs.getBool(AppConstants.prefOnboardingCompleted) ?? false,
        whisperModelName: prefs.getString(AppConstants.prefWhisperModel) ??
            AppConstants.whisperModelDefault,
        customModelUrl: prefs.getString(AppConstants.prefCustomModelUrl) ??
            AppConstants.defaultCustomModelUrl,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('Settings load error: $e');
    }
  }

  Future<void> setFontSize(double size) async {
    state = state.copyWith(
        fontSize:
            size.clamp(AppConstants.fontSizeMin, AppConstants.fontSizeMax));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefFontSize, state.fontSize);
  }

  Future<void> setDarkMode(bool isDark) async {
    state = state.copyWith(isDarkMode: isDark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefDarkMode, isDark);
  }

  Future<void> setHighContrast(bool enabled) async {
    state = state.copyWith(highContrast: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefHighContrast, enabled);
  }

  Future<void> setUserName(String name) async {
    state = state.copyWith(userName: name);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefUserName, name);
  }

  Future<void> addKeyword(String keyword) async {
    if (keyword.isEmpty || state.alertKeywords.contains(keyword)) return;
    final updated = [...state.alertKeywords, keyword];
    state = state.copyWith(alertKeywords: updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefAlertKeywords, updated);
  }

  Future<void> removeKeyword(String keyword) async {
    final updated = state.alertKeywords.where((k) => k != keyword).toList();
    state = state.copyWith(alertKeywords: updated);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(AppConstants.prefAlertKeywords, updated);
  }

  Future<void> setRecordDuration(int minutes) async {
    state = state.copyWith(recordDurationMinutes: minutes);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(AppConstants.prefRecordDuration, minutes);
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    state = state.copyWith(vibrationEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefVibrationEnabled, enabled);
  }

  Future<void> completeOnboarding() async {
    state = state.copyWith(onboardingCompleted: true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefOnboardingCompleted, true);
  }

  Future<void> resetKeywords() async {
    state = state.copyWith(alertKeywords: AppConstants.defaultAlertKeywords);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        AppConstants.prefAlertKeywords, AppConstants.defaultAlertKeywords);
  }

  Future<void> setWhisperModel(String modelName) async {
    state = state.copyWith(whisperModelName: modelName);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefWhisperModel, modelName);
  }

  Future<void> setCustomModelUrl(String url) async {
    state = state.copyWith(customModelUrl: url.trim());
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefCustomModelUrl, url.trim());
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);
