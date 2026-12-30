import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

@immutable
class SettingsState {
  // true → темная тема
  final bool isDarkMode;
  // Диапазон 12‑24 pt, используемый в слайдере
  final double fontSize;
  // Текущий язык
  final Locale locale;
  // Флаг включения push‑уведомлений
  final bool notificationsEnabled;
  // Имя устройства в сети
  final String deviceName;
  // Путь к папке, куда сохраняются полученные файлы
  final String downloadFolder;

  const SettingsState({
    required this.isDarkMode,
    required this.fontSize,
    required this.locale,
    required this.notificationsEnabled,
    required this.deviceName,
    required this.downloadFolder,
  });

  /// Вспомогательный метод, создающий копию с изменёнными полями
  SettingsState copyWith({
    bool? isDarkMode,
    double? fontSize,
    Locale? locale,
    bool? notificationsEnabled,
    String? deviceName,
    String? downloadFolder,
  }) {
    return SettingsState(
      isDarkMode: isDarkMode ?? this.isDarkMode,
      fontSize: fontSize ?? this.fontSize,
      locale: locale ?? this.locale,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      deviceName: deviceName ?? this.deviceName,
      downloadFolder: downloadFolder ?? this.downloadFolder,
    );
  }

  /// Начальные (по‑умолчанию) значения для приложения
  static const SettingsState initial = SettingsState(
    isDarkMode: false,
    fontSize: 16,
    locale: Locale('en'), // Английский язык по умолчанию
    notificationsEnabled: true,
    deviceName: 'MyDevice',
    downloadFolder: '',
  );
}

// -------------------------------------------------------------------
// SettingsNotifier – контроллер, изменяющий SettingsState.
// -------------------------------------------------------------------
class SettingsNotifier extends StateNotifier<SettingsState> {
  late SharedPreferences _prefs;

  SettingsNotifier() : super(SettingsState.initial) {
    _initializePreferences();
  }

  Future<void> _initializePreferences() async {
    _prefs = await SharedPreferences.getInstance();
    await _loadSettings();
  }

  Future<void> _loadSettings() async {
    final isDarkMode = _prefs.getBool('isDarkMode') ?? false;
    final fontSize = _prefs.getDouble('fontSize') ?? 16.0;
    final languageCode = _prefs.getString('languageCode') ?? 'en';
    final notificationsEnabled = _prefs.getBool('notificationsEnabled') ?? true;
    final deviceName = _prefs.getString('deviceName') ?? 'MyDevice';
    final downloadFolder = _prefs.getString('downloadFolder') ?? '';

    state = SettingsState(
      isDarkMode: isDarkMode,
      fontSize: fontSize,
      locale: Locale(languageCode),
      notificationsEnabled: notificationsEnabled,
      deviceName: deviceName,
      downloadFolder: downloadFolder,
    );
  }

  Future<void> _saveSettings() async {
    await _prefs.setBool('isDarkMode', state.isDarkMode);
    await _prefs.setDouble('fontSize', state.fontSize);
    await _prefs.setString('languageCode', state.locale.languageCode);
    await _prefs.setBool('notificationsEnabled', state.notificationsEnabled);
    await _prefs.setString('deviceName', state.deviceName);
    await _prefs.setString('downloadFolder', state.downloadFolder);
  }

  // ----- Тема -------------------------------------------------------
  void toggleTheme(bool isDark) {
    state = state.copyWith(isDarkMode: isDark);
    _saveSettings();
  }

  // ----- Размер шрифта ----------------------------------------------------
  void updateFontSize(double newSize) {
    state = state.copyWith(fontSize: newSize);
    _saveSettings();
  }

  // ----- Язык ------------------------------------------------------
  void updateLocale(Locale newLocale) {
    state = state.copyWith(locale: newLocale);
    _saveSettings();
  }

  // ----- Уведомления -------------------------------------------------
  void toggleNotifications(bool enabled) {
    state = state.copyWith(notificationsEnabled: enabled);
    _saveSettings();
  }

  // ----- Имя устройства -------------------------------------------------
  void setDeviceName(String name) {
    state = state.copyWith(deviceName: name);
    _saveSettings();
  }

  // ----- Папка загрузки -------------------------------------------------
  void setDownloadFolder(String path) {
    state = state.copyWith(downloadFolder: path);
    _saveSettings();
  }

  // ----- Сброс к значениям по умолчанию (необязательно) -----------------
  void resetAll() {
    state = SettingsState.initial;
  }
}

// ---------------------------------------------------------------------
// Riverpod‑провайдер, к которому UI может подписаться и читать/изменять данные.
// ---------------------------------------------------------------------
final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>(
  (ref) {
    return SettingsNotifier();
  },
);
