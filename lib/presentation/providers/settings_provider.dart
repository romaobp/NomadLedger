import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsState {
  final ThemeMode themeMode;
  final String defaultCurrency;
  final bool isOnboarded;
  final String locale; // 'es', 'en', 'pt', 'fr'
  final bool autoDetectCurrency;

  const SettingsState({
    this.themeMode = ThemeMode.system,
    this.defaultCurrency = 'USD',
    this.isOnboarded = false,
    this.locale = 'es',
    this.autoDetectCurrency = true,
  });

  SettingsState copyWith({
    ThemeMode? themeMode,
    String? defaultCurrency,
    bool? isOnboarded,
    String? locale,
    bool? autoDetectCurrency,
  }) =>
      SettingsState(
        themeMode: themeMode ?? this.themeMode,
        defaultCurrency: defaultCurrency ?? this.defaultCurrency,
        isOnboarded: isOnboarded ?? this.isOnboarded,
        locale: locale ?? this.locale,
        autoDetectCurrency: autoDetectCurrency ?? this.autoDetectCurrency,
      );
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState()) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final themeStr = prefs.getString('theme_mode') ?? 'system';
    final currency = prefs.getString('default_currency') ?? 'USD';
    final onboarded = prefs.getBool('is_onboarded') ?? false;
    final locale = prefs.getString('app_locale') ?? 'es';
    final autoCurrency = prefs.getBool('auto_detect_currency') ?? true;
    state = SettingsState(
      themeMode: ThemeMode.values.firstWhere((t) => t.name == themeStr, orElse: () => ThemeMode.system),
      defaultCurrency: currency,
      isOnboarded: onboarded,
      locale: locale,
      autoDetectCurrency: autoCurrency,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('theme_mode', mode.name);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> setDefaultCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('default_currency', currency);
    state = state.copyWith(defaultCurrency: currency);
  }

  Future<void> setLocale(String locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_locale', locale);
    state = state.copyWith(locale: locale);
  }

  Future<void> setAutoDetectCurrency(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('auto_detect_currency', value);
    state = state.copyWith(autoDetectCurrency: value);
  }

  Future<void> completeOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_onboarded', true);
    state = state.copyWith(isOnboarded: true);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) => SettingsNotifier());