import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeModeNotifier extends Notifier<ThemeMode> {
  static const String _storageKey = 'app_theme_mode';
  bool _userChanged = false;

  @override
  ThemeMode build() {
    _userChanged = false;
    Future.microtask(_load);
    return ThemeMode.system;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!ref.mounted || _userChanged) return;
      final saved = prefs.getString(_storageKey);
      if (saved == null) return;
      state = ThemeMode.values.firstWhere(
        (mode) => mode.name == saved,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      // Bỏ qua trong môi trường test chưa mock plugin SharedPreferences
    }
  }

  void toggle(bool isCurrentlyDark) {
    _userChanged = true;
    final next = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
    state = next;
    unawaited(_save(next));
  }

  Future<void> _save(ThemeMode mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, mode.name);
    } catch (_) {
      // Bỏ qua trong môi trường test chưa mock plugin SharedPreferences
    }
  }
}

final themeModeProvider = NotifierProvider<ThemeModeNotifier, ThemeMode>(
  ThemeModeNotifier.new,
);
