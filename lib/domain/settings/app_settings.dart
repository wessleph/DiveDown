import '../share/share_card.dart';
import '../units/unit_formatter.dart';

/// „Darstellung“ in the settings (ui-spec §5.11).
enum AppThemeMode { system, light, dark }

/// „Sprache“ in the settings (ui-spec §5.11, ADR 0009): the phone's
/// language or one of the three app languages.
enum AppLanguage { system, de, en, es }

/// The layers of the profile chart with their own axis (ui-spec §6, T37).
enum ProfileLayer { temperature, pressure, consumption, pulse }

/// Small app-wide settings kept in the local database.
abstract interface class AppSettings {
  /// The diver that logbook and import work for (ui-spec §2), null on the
  /// very first start.
  Future<String?> activeDiverId();
  Future<void> setActiveDiverId(String id);

  /// System when never set.
  Future<AppThemeMode> themeMode();
  Future<void> setThemeMode(AppThemeMode mode);

  /// System when never set (ADR 0009).
  Future<AppLanguage> appLanguage();
  Future<void> setAppLanguage(AppLanguage language);

  /// Metric when never set (ADR 0010).
  Future<UnitSystem> unitSystem();
  Future<void> setUnitSystem(UnitSystem system);

  /// When the last backup was shared (ui-spec §5.12), null if never.
  Future<DateTime?> lastBackupAt();
  Future<void> setLastBackupAt(DateTime at);

  /// First start of the app; set on the first call (T11.8).
  Future<DateTime> backupBaseline();

  /// „✕“ on the reminder hides it until then (T11.8).
  Future<DateTime?> backupReminderSnoozedUntil();
  Future<void> setBackupReminderSnoozedUntil(DateTime until);

  /// The profile layers last switched on (ui-spec §6 „Zustand wird gemerkt“,
  /// T38); null until the diver changes them.
  Future<List<ProfileLayer>?> profileLayers();
  Future<void> setProfileLayers(List<ProfileLayer> layers);

  /// Size, opacity and position of the share card last used (ui-spec
  /// §5.16, T43.4); null until the diver shares for the first time.
  Future<ShareCardLayout?> shareCardLayout();
  Future<void> setShareCardLayout(ShareCardLayout layout);
}
