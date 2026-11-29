import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../network/api_client.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final bool biometricEnabled;
  final String serverUrl;

  const AppSettingsState({
    this.themeMode = ThemeMode.dark,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.biometricEnabled = false,
    this.serverUrl = AppConstants.defaultBaseUrl,
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    bool? soundEnabled,
    bool? vibrationEnabled,
    bool? biometricEnabled,
    String? serverUrl,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      biometricEnabled: biometricEnabled ?? this.biometricEnabled,
      serverUrl: serverUrl ?? this.serverUrl,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  AppSettingsNotifier() : super(const AppSettingsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString(AppConstants.keyThemeMode) ?? 'dark';
    final sound = prefs.getBool(AppConstants.keySoundEnabled) ?? true;
    final vib = prefs.getBool(AppConstants.keyVibrationEnabled) ?? true;
    final bio = prefs.getBool(AppConstants.keyBiometricEnabled) ?? false;
    final rawCustomUrl = prefs.getString(AppConstants.keyServerUrl);
    final customUrl = (rawCustomUrl != null &&
            rawCustomUrl.contains('test-unihub-api.vercel.app'))
        ? null
        : rawCustomUrl;

    state = AppSettingsState(
      themeMode: themeStr == 'light' ? ThemeMode.light : ThemeMode.dark,
      soundEnabled: sound,
      vibrationEnabled: vib,
      biometricEnabled: bio,
      serverUrl: (customUrl != null && customUrl.isNotEmpty)
          ? customUrl
          : AppConstants.defaultBaseUrl,
    );
  }

  Future<void> toggleTheme() async {
    final next = state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    state = state.themeMode == ThemeMode.dark
        ? state.copyWith(themeMode: ThemeMode.light)
        : state.copyWith(themeMode: ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.keyThemeMode,
      next == ThemeMode.light ? 'light' : 'dark',
    );
  }

  Future<void> setSoundEnabled(bool enabled) async {
    state = state.copyWith(soundEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keySoundEnabled, enabled);
  }

  Future<void> setVibrationEnabled(bool enabled) async {
    state = state.copyWith(vibrationEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyVibrationEnabled, enabled);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    state = state.copyWith(biometricEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.keyBiometricEnabled, enabled);
  }

  Future<void> setServerUrl(String? rawUrl) async {
    await ApiClient.instance.setCustomBaseUrl(rawUrl);
    state = state.copyWith(serverUrl: ApiClient.instance.currentBaseUrl);
  }
}

final settingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>(
  (ref) => AppSettingsNotifier(),
);
