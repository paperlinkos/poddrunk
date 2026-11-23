import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../library/services/weather_service.dart';

class SettingsState {
  final int seekIntervalSeconds; // 10, 15, 30, 60
  final ThemeMode themeMode;
  final bool enableOnlineWeather;
  final String openMeteoEndpoint;
  final double? manualLatitude;
  final double? manualLongitude;

  const SettingsState({
    this.seekIntervalSeconds = 30,
    this.themeMode = ThemeMode.system,
    this.enableOnlineWeather = false,
    this.openMeteoEndpoint = WeatherService.defaultEndpoint,
    this.manualLatitude,
    this.manualLongitude,
  });

  SettingsState copyWith({
    int? seekIntervalSeconds,
    ThemeMode? themeMode,
    bool? enableOnlineWeather,
    String? openMeteoEndpoint,
    double? manualLatitude,
    double? manualLongitude,
    bool clearManualCoordinates = false,
  }) {
    return SettingsState(
      seekIntervalSeconds: seekIntervalSeconds ?? this.seekIntervalSeconds,
      themeMode: themeMode ?? this.themeMode,
      enableOnlineWeather: enableOnlineWeather ?? this.enableOnlineWeather,
      openMeteoEndpoint: openMeteoEndpoint ?? this.openMeteoEndpoint,
      manualLatitude: clearManualCoordinates ? null : (manualLatitude ?? this.manualLatitude),
      manualLongitude: clearManualCoordinates ? null : (manualLongitude ?? this.manualLongitude),
    );
  }
}

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState()) {
    _loadSettings();
  }

  static const String _keySeek = 'poddrunk_seek_interval';
  static const String _keyTheme = 'poddrunk_theme_mode';
  static const String _keyOnlineWeather = 'poddrunk_online_weather';
  static const String _keyOpenMeteoEndpoint = 'poddrunk_open_meteo_endpoint';
  static const String _keyManualLat = 'poddrunk_manual_latitude';
  static const String _keyManualLon = 'poddrunk_manual_longitude';

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final seek = prefs.getInt(_keySeek) ?? 30;
    final themeIdx = prefs.getInt(_keyTheme) ?? 0;
    final onlineWeather = prefs.getBool(_keyOnlineWeather) ?? false;
    final openMeteoEndpoint = prefs.getString(_keyOpenMeteoEndpoint) ?? WeatherService.defaultEndpoint;
    final manualLat = prefs.getDouble(_keyManualLat);
    final manualLon = prefs.getDouble(_keyManualLon);

    ThemeMode mode;
    switch (themeIdx) {
      case 1:
        mode = ThemeMode.light;
        break;
      case 2:
        mode = ThemeMode.dark;
        break;
      default:
        mode = ThemeMode.system;
    }

    state = SettingsState(
      seekIntervalSeconds: seek,
      themeMode: mode,
      enableOnlineWeather: onlineWeather,
      openMeteoEndpoint: openMeteoEndpoint,
      manualLatitude: manualLat,
      manualLongitude: manualLon,
    );
  }

  Future<void> setSeekInterval(int seconds) async {
    state = state.copyWith(seekIntervalSeconds: seconds);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keySeek, seconds);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    final prefs = await SharedPreferences.getInstance();
    int idx = 0;
    if (mode == ThemeMode.light) idx = 1;
    if (mode == ThemeMode.dark) idx = 2;
    await prefs.setInt(_keyTheme, idx);
  }

  Future<void> setEnableOnlineWeather(bool enabled) async {
    WeatherService.clearCache();
    state = state.copyWith(enableOnlineWeather: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyOnlineWeather, enabled);
  }

  Future<void> setOpenMeteoEndpoint(String endpoint) async {
    final normalized = endpoint.trim().isEmpty ? WeatherService.defaultEndpoint : endpoint.trim();
    WeatherService.clearCache();
    state = state.copyWith(openMeteoEndpoint: normalized);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyOpenMeteoEndpoint, normalized);
  }

  Future<void> setManualCoordinates(double? lat, double? lon) async {
    WeatherService.clearCache();
    final prefs = await SharedPreferences.getInstance();
    if (lat != null && lon != null) {
      state = state.copyWith(manualLatitude: lat, manualLongitude: lon);
      await prefs.setDouble(_keyManualLat, lat);
      await prefs.setDouble(_keyManualLon, lon);
    } else {
      state = state.copyWith(clearManualCoordinates: true);
      await prefs.remove(_keyManualLat);
      await prefs.remove(_keyManualLon);
    }
  }

  Future<void> resetManualCoordinates() async {
    await setManualCoordinates(null, null);
  }

  Future<void> resetOpenMeteoEndpoint() async {
    await setOpenMeteoEndpoint(WeatherService.defaultEndpoint);
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});
