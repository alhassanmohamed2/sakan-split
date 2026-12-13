import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.system,
    this.selectedGroupId,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final String? selectedGroupId;

  bool get isArabic => locale.languageCode == 'ar';

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? selectedGroupId,
    bool clearSelectedGroup = false,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      selectedGroupId: clearSelectedGroup
          ? null
          : (selectedGroupId ?? this.selectedGroupId),
    );
  }
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _keyLocale = 'app_locale';
  static const _keyTheme = 'app_theme';
  static const _keyGroup = 'selected_group_id';

  @override
  AppSettings build() {
    _loadFromPrefs();
    return const AppSettings();
  }

  Future<void> _loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_keyLocale) ?? 'en';
    final themeIndex = prefs.getInt(_keyTheme) ?? 0;
    final groupId = prefs.getString(_keyGroup);

    state = AppSettings(
      locale: Locale(lang),
      themeMode: ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      selectedGroupId: groupId,
    );
  }

  Future<void> toggleLocale() async {
    final next = state.isArabic ? const Locale('en') : const Locale('ar');
    state = state.copyWith(locale: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, next.languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTheme, mode.index);
  }

  Future<void> selectGroup(String? groupId) async {
    state = groupId == null
        ? state.copyWith(clearSelectedGroup: true)
        : state.copyWith(selectedGroupId: groupId);
    final prefs = await SharedPreferences.getInstance();
    if (groupId == null) {
      await prefs.remove(_keyGroup);
    } else {
      await prefs.setString(_keyGroup, groupId);
    }
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
