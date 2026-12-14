import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppWorkspaceMode { apartment, personalWallet }

class AppSettings {
  const AppSettings({
    this.locale = const Locale('en'),
    this.themeMode = ThemeMode.system,
    this.selectedGroupId,
    this.notificationsEnabled = true,
    this.workspaceMode = AppWorkspaceMode.apartment,
  });

  final Locale locale;
  final ThemeMode themeMode;
  final String? selectedGroupId;
  final bool notificationsEnabled;
  final AppWorkspaceMode workspaceMode;

  bool get isArabic => locale.languageCode == 'ar';
  bool get isPersonalWallet => workspaceMode == AppWorkspaceMode.personalWallet;

  AppSettings copyWith({
    Locale? locale,
    ThemeMode? themeMode,
    String? selectedGroupId,
    bool clearSelectedGroup = false,
    bool? notificationsEnabled,
    AppWorkspaceMode? workspaceMode,
  }) {
    return AppSettings(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
      selectedGroupId: clearSelectedGroup
          ? null
          : (selectedGroupId ?? this.selectedGroupId),
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      workspaceMode: workspaceMode ?? this.workspaceMode,
    );
  }
}

class SettingsNotifier extends Notifier<AppSettings> {
  static const _keyLocale = 'app_locale';
  static const _keyTheme = 'app_theme';
  static const _keyGroup = 'selected_group_id';
  static const _keyNotifs = 'notifications_enabled';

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
    final notifs = prefs.getBool(_keyNotifs) ?? true;

    state = state.copyWith(
      locale: Locale(lang),
      themeMode:
          ThemeMode.values[themeIndex.clamp(0, ThemeMode.values.length - 1)],
      selectedGroupId: groupId,
      notificationsEnabled: notifs,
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

  Future<void> toggleNotifications() async {
    final next = !state.notificationsEnabled;
    state = state.copyWith(notificationsEnabled: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyNotifs, next);
  }

  void setWorkspaceMode(AppWorkspaceMode mode) {
    state = state.copyWith(workspaceMode: mode);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);
