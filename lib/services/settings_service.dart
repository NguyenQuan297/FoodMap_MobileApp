import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

import 'hive_boxes.dart';

class SettingsService {
  SettingsService._();

  static const String _kThemeMode = 'themeMode';
  static const String _kNotifications = 'notifications';
  static const String _kAutoSavePhotos = 'autoSavePhotos';

  static Box get _box => Hive.box(HiveBoxes.settings);

  static ThemeMode getThemeMode() {
    final String s = _box.get(_kThemeMode, defaultValue: 'light') as String;
    switch (s) {
      case 'dark':
        return ThemeMode.dark;
      case 'system':
        return ThemeMode.system;
      case 'light':
      default:
        return ThemeMode.light;
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    await _box.put(_kThemeMode, mode.name);
  }

  static bool getNotifications() {
    return _box.get(_kNotifications, defaultValue: true) as bool;
  }

  static Future<void> setNotifications(bool value) async {
    await _box.put(_kNotifications, value);
  }

  static bool getAutoSavePhotos() {
    return _box.get(_kAutoSavePhotos, defaultValue: false) as bool;
  }

  static Future<void> setAutoSavePhotos(bool value) async {
    await _box.put(_kAutoSavePhotos, value);
  }
}
