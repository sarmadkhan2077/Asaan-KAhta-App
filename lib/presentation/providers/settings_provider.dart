import 'package:flutter_riverpod/flutter_riverpod.dart';

/// FR-SET-007 – Theme options
enum AppThemeMode { light, dark, system }

/// FR-SET-009 – simple security toggle state (real biometric/PIN
/// enforcement needs `local_auth`, flagged as a stub in the screen).
class SettingsState {
  final AppThemeMode themeMode; // FR-SET-007
  final String language; // FR-SET-006 (mirrors Business Profile's own language field for app-wide UI)
  final bool biometricLoginEnabled; // FR-SET-009
  final bool autoLockEnabled;
  final int autoLockMinutes;

  const SettingsState({
    this.themeMode = AppThemeMode.system,
    this.language = 'English',
    this.biometricLoginEnabled = false,
    this.autoLockEnabled = false,
    this.autoLockMinutes = 5,
  });

  SettingsState copyWith({AppThemeMode? themeMode, String? language, bool? biometricLoginEnabled, bool? autoLockEnabled, int? autoLockMinutes}) {
    return SettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      biometricLoginEnabled: biometricLoginEnabled ?? this.biometricLoginEnabled,
      autoLockEnabled: autoLockEnabled ?? this.autoLockEnabled,
      autoLockMinutes: autoLockMinutes ?? this.autoLockMinutes,
    );
  }
}

/// App-level settings that are NOT already owned by another module.
/// Business Profile (currency, tax, business hours), Notification
/// Preferences, and Team Management already have their own providers
/// built in earlier modules — this notifier deliberately does NOT
/// duplicate them. Its Settings screen instead LINKS to those existing
/// screens (FR-SET-001/002/014/017), and only owns the handful of
/// truly device/app-level preferences below (FR-SET-006/007/009).
class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState());

  void setThemeMode(AppThemeMode mode) => state = state.copyWith(themeMode: mode);
  void setLanguage(String language) => state = state.copyWith(language: language);
  void setBiometricLogin(bool enabled) => state = state.copyWith(biometricLoginEnabled: enabled);
  void setAutoLock(bool enabled, {int? minutes}) => state = state.copyWith(autoLockEnabled: enabled, autoLockMinutes: minutes);

  /// FR-SET-019 – Reset Settings to defaults
  void resetToDefaults() => state = const SettingsState();
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});