import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppAppearance { dark, light, system }

class PreferencesProvider extends ChangeNotifier {
  AppAppearance _appearance = AppAppearance.dark;
  String _lang = 'id'; // 'id' atau 'en'
  bool _pushNotifications = true;
  bool _soundAlerts = false;
  String _subscriptionAudience = 'individual'; // 'individual' | 'family'
  String _selectedTier = 'pro'; // 'basic' | 'pro' | 'max'
  int _selectedMonths = 3; // 1, 3, 6, 12

  AppAppearance get appearance => _appearance;
  String get lang => _lang;
  bool get isEn => _lang == 'en';
  bool get pushNotifications => _pushNotifications;
  bool get soundAlerts => _soundAlerts;
  String get subscriptionAudience => _subscriptionAudience;
  String get selectedTier => _selectedTier;
  int get selectedMonths => _selectedMonths;

  ThemeMode get themeMode => switch (_appearance) {
        AppAppearance.dark => ThemeMode.dark,
        AppAppearance.light => ThemeMode.light,
        AppAppearance.system => ThemeMode.system,
      };

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final appStr = prefs.getString('app_appearance') ?? 'dark';
      _appearance = switch (appStr) {
        'light' => AppAppearance.light,
        'system' => AppAppearance.system,
        _ => AppAppearance.dark,
      };
      _lang = prefs.getString('app_lang') ?? 'id';
      _pushNotifications = prefs.getBool('pref_push_notif') ?? true;
      _soundAlerts = prefs.getBool('pref_sound_alert') ?? false;
      _subscriptionAudience =
          prefs.getString('pref_sub_audience') ?? 'individual';
      _selectedTier = prefs.getString('pref_sub_tier') ?? 'pro';
      _selectedMonths = prefs.getInt('pref_sub_months') ?? 3;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setAppearance(AppAppearance value) async {
    if (_appearance == value) return;
    _appearance = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_appearance', value.name);
    } catch (_) {}
  }

  Future<void> setLang(String code) async {
    final normalized = code == 'en' ? 'en' : 'id';
    if (_lang == normalized) return;
    _lang = normalized;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_lang', _lang);
    } catch (_) {}
  }

  Future<void> setPushNotifications(bool value) async {
    _pushNotifications = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pref_push_notif', value);
    } catch (_) {}
  }

  Future<void> setSoundAlerts(bool value) async {
    _soundAlerts = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('pref_sound_alert', value);
    } catch (_) {}
  }

  Future<void> setSubscriptionAudience(String audience) async {
    _subscriptionAudience = audience;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pref_sub_audience', audience);
    } catch (_) {}
  }

  Future<void> setSelectedTier(String tier) async {
    final norm = switch (tier) {
      'basic' => 'basic',
      'max' => 'max',
      _ => 'pro',
    };
    if (_selectedTier == norm) return;
    _selectedTier = norm;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('pref_sub_tier', norm);
    } catch (_) {}
  }

  Future<void> setSelectedMonths(int months) async {
    _selectedMonths = months;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('pref_sub_months', months);
    } catch (_) {}
  }
}
