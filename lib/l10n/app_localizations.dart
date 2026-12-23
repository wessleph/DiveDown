import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'DiveDown'**
  String get appTitle;

  /// Bottom navigation: dive log tab
  ///
  /// In de, this message translates to:
  /// **'Logbuch'**
  String get navLogbook;

  /// Button that opens the choice of the source
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get navImport;

  /// Bottom navigation: personal diver profile tab
  ///
  /// In de, this message translates to:
  /// **'Profil'**
  String get navProfile;

  /// Settings page and the gear that opens it
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @retry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get retry;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @undo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get undo;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// Shown instead of a value that is not known
  ///
  /// In de, this message translates to:
  /// **'—'**
  String get valueMissing;

  /// No description provided for @startupError.
  ///
  /// In de, this message translates to:
  /// **'Das Logbuch konnte nicht geöffnet werden.'**
  String get startupError;

  /// No description provided for @settingsLicences.
  ///
  /// In de, this message translates to:
  /// **'Open-Source-Lizenzen'**
  String get settingsLicences;

  /// No description provided for @settingsSectionDiver.
  ///
  /// In de, this message translates to:
  /// **'TAUCHER'**
  String get settingsSectionDiver;

  /// No description provided for @settingsSectionDevices.
  ///
  /// In de, this message translates to:
  /// **'GERÄTE'**
  String get settingsSectionDevices;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In de, this message translates to:
  /// **'DARSTELLUNG'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionAbout.
  ///
  /// In de, this message translates to:
  /// **'ÜBER DIVEDOWN'**
  String get settingsSectionAbout;

  /// No description provided for @settingsSectionData.
  ///
  /// In de, this message translates to:
  /// **'DATEN'**
  String get settingsSectionData;

  /// No description provided for @settingsSectionHelp.
  ///
  /// In de, this message translates to:
  /// **'HILFE'**
  String get settingsSectionHelp;

  /// No description provided for @diagnosticsTitle.
  ///
  /// In de, this message translates to:
  /// **'Diagnose-Logs teilen'**
  String get diagnosticsTitle;

  /// No description provided for @diagnosticsInfo.
  ///
  /// In de, this message translates to:
  /// **'Hilf bei der Fehlersuche: Schicke das Protokoll an den Entwickler. Es enthält keine Orte, Namen oder Gesundheitswerte.'**
  String get diagnosticsInfo;

  /// No description provided for @diagnosticsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Einträge im Protokoll.'**
  String get diagnosticsEmpty;

  /// No description provided for @diagnosticsMore.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{… 1 weitere Zeile} other{… {count} weitere Zeilen}}'**
  String diagnosticsMore(int count);

  /// No description provided for @diagnosticsShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get diagnosticsShare;

  /// No description provided for @diagnosticsHint.
  ///
  /// In de, this message translates to:
  /// **'Am besten per Mail.'**
  String get diagnosticsHint;

  /// No description provided for @diagnosticsFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Protokoll konnte nicht geteilt werden.'**
  String get diagnosticsFailed;

  /// No description provided for @sendLogs.
  ///
  /// In de, this message translates to:
  /// **'Logs an Entwickler senden'**
  String get sendLogs;

  /// No description provided for @backupEntry.
  ///
  /// In de, this message translates to:
  /// **'Logbuch sichern'**
  String get backupEntry;

  /// No description provided for @restoreEntry.
  ///
  /// In de, this message translates to:
  /// **'Logbuch wiederherstellen'**
  String get restoreEntry;

  /// No description provided for @backupInfo.
  ///
  /// In de, this message translates to:
  /// **'Erstellt eine Datei mit allen Tauchgängen. Speichere sie z. B. in „Dateien“ oder schicke sie dir per Mail.'**
  String get backupInfo;

  /// No description provided for @backupWarning.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist nicht verschlüsselt und enthält Gesundheitsdaten (Puls).'**
  String get backupWarning;

  /// No description provided for @backupCreate.
  ///
  /// In de, this message translates to:
  /// **'Sicherung erstellen'**
  String get backupCreate;

  /// No description provided for @backupCreated.
  ///
  /// In de, this message translates to:
  /// **'Sicherung erstellt'**
  String get backupCreated;

  /// No description provided for @backupFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Sicherung konnte nicht erstellt werden.'**
  String get backupFailed;

  /// No description provided for @restoreSummary.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Sicherung vom {date} · 1 Tauchgang} other{Sicherung vom {date} · {count} Tauchgänge}}'**
  String restoreSummary(String date, int count);

  /// No description provided for @restoreReplaceInfo.
  ///
  /// In de, this message translates to:
  /// **'Dein aktuelles Logbuch wird ersetzt. Vorher wird automatisch eine Kopie angelegt.'**
  String get restoreReplaceInfo;

  /// No description provided for @restoreAction.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get restoreAction;

  /// No description provided for @restoreRunning.
  ///
  /// In de, this message translates to:
  /// **'Logbuch wird wiederhergestellt …'**
  String get restoreRunning;

  /// No description provided for @restoreDone.
  ///
  /// In de, this message translates to:
  /// **'Wiederhergestellt'**
  String get restoreDone;

  /// No description provided for @restoreInvalid.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist keine gültige DiveDown-Sicherung.'**
  String get restoreInvalid;

  /// No description provided for @restoreCorrupt.
  ///
  /// In de, this message translates to:
  /// **'Die Sicherung ist beschädigt und kann nicht verwendet werden.'**
  String get restoreCorrupt;

  /// No description provided for @restoreNewer.
  ///
  /// In de, this message translates to:
  /// **'Diese Sicherung stammt aus einer neueren DiveDown-Version. Bitte aktualisiere die App zuerst.'**
  String get restoreNewer;

  /// No description provided for @restoreTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß für eine DiveDown-Sicherung.'**
  String get restoreTooLarge;

  /// No description provided for @restoreFailed.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch ist unverändert.'**
  String get restoreFailed;

  /// No description provided for @restoreFailedDamaged.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch konnte nicht zurückgeholt werden. Eine Kopie liegt noch auf diesem Gerät. Lösche die App nicht und melde dich beim Entwickler.'**
  String get restoreFailedDamaged;

  /// No description provided for @restoreFailedNoCopy.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch kann nicht gelesen werden. Lösche die App nicht und melde dich beim Entwickler.'**
  String get restoreFailedNoCopy;

  /// No description provided for @saveFailed.
  ///
  /// In de, this message translates to:
  /// **'Speichern fehlgeschlagen. Deine Eingaben sind noch da. Versuch es erneut.'**
  String get saveFailed;

  /// No description provided for @changeFailed.
  ///
  /// In de, this message translates to:
  /// **'Änderung nicht gespeichert. Versuch es erneut.'**
  String get changeFailed;

  /// No description provided for @undoFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Tauchgang ist noch gelöscht. Versuch es erneut.'**
  String get undoFailed;

  /// No description provided for @deleteFailed.
  ///
  /// In de, this message translates to:
  /// **'Löschen fehlgeschlagen. Der Tauchgang ist noch da. Versuch es erneut.'**
  String get deleteFailed;

  /// No description provided for @storageFull.
  ///
  /// In de, this message translates to:
  /// **'Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.'**
  String get storageFull;

  /// No description provided for @reminderNever.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Sicherung.'**
  String get reminderNever;

  /// No description provided for @reminderLast.
  ///
  /// In de, this message translates to:
  /// **'Letzte Sicherung vor {days} Tagen.'**
  String reminderLast(int days);

  /// No description provided for @reminderAction.
  ///
  /// In de, this message translates to:
  /// **'Jetzt sichern'**
  String get reminderAction;

  /// No description provided for @reminderDismiss.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung ausblenden'**
  String get reminderDismiss;

  /// No description provided for @settingsName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get settingsName;

  /// No description provided for @settingsRenameTitle.
  ///
  /// In de, this message translates to:
  /// **'Name ändern'**
  String get settingsRenameTitle;

  /// No description provided for @settingsStartNumber.
  ///
  /// In de, this message translates to:
  /// **'Nummerierung beginnt bei'**
  String get settingsStartNumber;

  /// No description provided for @settingsStartNumberHint.
  ///
  /// In de, this message translates to:
  /// **'Für Tauchgänge aus früheren Logbüchern'**
  String get settingsStartNumberHint;

  /// No description provided for @settingsStartNumberInvalid.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Zahl von 1 bis 9999 eingeben.'**
  String get settingsStartNumberInvalid;

  /// No description provided for @settingsShiftTitle.
  ///
  /// In de, this message translates to:
  /// **'Nummern verschieben?'**
  String get settingsShiftTitle;

  /// No description provided for @settingsShiftBody.
  ///
  /// In de, this message translates to:
  /// **'Aus #{from}–#{to} werden #{newFrom}–#{newTo}.'**
  String settingsShiftBody(int from, int to, int newFrom, int newTo);

  /// No description provided for @settingsShift.
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get settingsShift;

  /// No description provided for @settingsNoDevices.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Tauchcomputer verbunden.'**
  String get settingsNoDevices;

  /// No description provided for @settingsConnectDevice.
  ///
  /// In de, this message translates to:
  /// **'Tauchcomputer verbinden'**
  String get settingsConnectDevice;

  /// No description provided for @settingsLastDive.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt: {date}'**
  String settingsLastDive(String date);

  /// No description provided for @settingsNoDivesYet.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tauchgänge'**
  String get settingsNoDivesYet;

  /// No description provided for @settingsForgetTooltip.
  ///
  /// In de, this message translates to:
  /// **'{name} vergessen'**
  String settingsForgetTooltip(String name);

  /// No description provided for @settingsForgetTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} vergessen?'**
  String settingsForgetTitle(String name);

  /// No description provided for @settingsForgetBody.
  ///
  /// In de, this message translates to:
  /// **'Beim nächsten Übertragen werden alle Tauchgänge erneut gelesen; Duplikate werden erkannt.'**
  String get settingsForgetBody;

  /// No description provided for @settingsForget.
  ///
  /// In de, this message translates to:
  /// **'Vergessen'**
  String get settingsForget;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get settingsThemeDark;

  /// No description provided for @settingsVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @settingsLibdc.
  ///
  /// In de, this message translates to:
  /// **'libdivecomputer {version}'**
  String settingsLibdc(String version);

  /// No description provided for @settingsLicence.
  ///
  /// In de, this message translates to:
  /// **'Lizenz: GPL-3.0-or-later'**
  String get settingsLicence;

  /// No description provided for @settingsPrivacy.
  ///
  /// In de, this message translates to:
  /// **'Datenschutzerklärung'**
  String get settingsPrivacy;

  /// No description provided for @settingsSource.
  ///
  /// In de, this message translates to:
  /// **'Quellcode'**
  String get settingsSource;

  /// No description provided for @siteUseNew.
  ///
  /// In de, this message translates to:
  /// **'‚{name}‘ als neuen Tauchplatz verwenden'**
  String siteUseNew(String name);

  /// No description provided for @welcomeTitle.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei DiveDown'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In de, this message translates to:
  /// **'Wer taucht? Den Namen kannst du später in den Einstellungen ändern.'**
  String get welcomeBody;

  /// No description provided for @welcomeName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get welcomeName;

  /// No description provided for @welcomeNameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib einen Namen ein.'**
  String get welcomeNameMissing;

  /// No description provided for @welcomeStart.
  ///
  /// In de, this message translates to:
  /// **'Los geht’s'**
  String get welcomeStart;

  /// No description provided for @welcomeLocalOnly.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten bleiben auf diesem Gerät.'**
  String get welcomeLocalOnly;

  /// No description provided for @tourEntry.
  ///
  /// In de, this message translates to:
  /// **'Rundgang ansehen'**
  String get tourEntry;

  /// No description provided for @tourBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get tourBack;

  /// No description provided for @tourNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get tourNext;

  /// No description provided for @tourDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get tourDone;

  /// No description provided for @tourSkip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get tourSkip;

  /// No description provided for @tourClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get tourClose;

  /// No description provided for @tourPage.
  ///
  /// In de, this message translates to:
  /// **'{page} von {count}'**
  String tourPage(int page, int count);

  /// No description provided for @tourPageSpoken.
  ///
  /// In de, this message translates to:
  /// **'Seite {page} von {count}'**
  String tourPageSpoken(int page, int count);

  /// No description provided for @tourAddTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge eintragen'**
  String get tourAddTitle;

  /// No description provided for @tourAddManual.
  ///
  /// In de, this message translates to:
  /// **'Von Hand'**
  String get tourAddManual;

  /// No description provided for @tourAddManualText.
  ///
  /// In de, this message translates to:
  /// **'Tippe im Logbuch oben rechts auf das Plus und dann auf ‚Manuell eintragen‘.'**
  String get tourAddManualText;

  /// No description provided for @tourAddComputer.
  ///
  /// In de, this message translates to:
  /// **'Tauchcomputer'**
  String get tourAddComputer;

  /// No description provided for @tourAddComputerText.
  ///
  /// In de, this message translates to:
  /// **'Tippe im Logbuch oben rechts auf das Plus und übertrage deine Tauchgänge per Bluetooth.'**
  String get tourAddComputerText;

  /// No description provided for @tourAddFit.
  ///
  /// In de, this message translates to:
  /// **'FIT-Datei'**
  String get tourAddFit;

  /// No description provided for @tourAddFitText.
  ///
  /// In de, this message translates to:
  /// **'Importiere Dateien aus der Suunto-App oder von Garmin.'**
  String get tourAddFitText;

  /// No description provided for @tourAddHealth.
  ///
  /// In de, this message translates to:
  /// **'Apple Health'**
  String get tourAddHealth;

  /// No description provided for @tourAddHealthText.
  ///
  /// In de, this message translates to:
  /// **'Importiere Tauchgänge deiner Apple Watch. Benötigt iOS 17 oder neuer.'**
  String get tourAddHealthText;

  /// No description provided for @tourLogbookTitle.
  ///
  /// In de, this message translates to:
  /// **'Logbuch und Statistik'**
  String get tourLogbookTitle;

  /// No description provided for @tourLogbookList.
  ///
  /// In de, this message translates to:
  /// **'Logbuch'**
  String get tourLogbookList;

  /// No description provided for @tourLogbookListText.
  ///
  /// In de, this message translates to:
  /// **'Hier stehen alle deine Tauchgänge, der neueste oben. Tippe auf einen Tauchgang, um alle Angaben zu sehen und vor oder zurück zu blättern.'**
  String get tourLogbookListText;

  /// No description provided for @tourLogbookSearch.
  ///
  /// In de, this message translates to:
  /// **'Suche und Filter'**
  String get tourLogbookSearch;

  /// No description provided for @tourLogbookSearchText.
  ///
  /// In de, this message translates to:
  /// **'Suche nach Tauchplatz, Notizen oder Tauchpartner und filtere nach Jahr, Tauchgangsart oder Bewertung.'**
  String get tourLogbookSearchText;

  /// No description provided for @tourLogbookStats.
  ///
  /// In de, this message translates to:
  /// **'Statistik und Weltkarte'**
  String get tourLogbookStats;

  /// No description provided for @tourLogbookStatsText.
  ///
  /// In de, this message translates to:
  /// **'Unter ‚Statistik‘ siehst du deine Offline-Weltkarte, Rekorde, Jahre und Tauchplätze.'**
  String get tourLogbookStatsText;

  /// No description provided for @tourProfileTitle.
  ///
  /// In de, this message translates to:
  /// **'Dein Tauchprofil'**
  String get tourProfileTitle;

  /// No description provided for @tourProfileIntro.
  ///
  /// In de, this message translates to:
  /// **'Bei Tauchgängen mit aufgezeichneten Messwerten kannst du mehr sehen:'**
  String get tourProfileIntro;

  /// No description provided for @tourProfileValues.
  ///
  /// In de, this message translates to:
  /// **'Werte'**
  String get tourProfileValues;

  /// No description provided for @tourProfileValuesText.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf die Kurve, um Tiefe und andere Werte zu diesem Zeitpunkt zu sehen.'**
  String get tourProfileValuesText;

  /// No description provided for @tourProfileLayers.
  ///
  /// In de, this message translates to:
  /// **'Ebenen'**
  String get tourProfileLayers;

  /// No description provided for @tourProfileLayersText.
  ///
  /// In de, this message translates to:
  /// **'Blende Temperatur, Flaschendruck, Luftverbrauch oder Puls ein, wenn es diese Werte gibt.'**
  String get tourProfileLayersText;

  /// No description provided for @tourProfileFullscreen.
  ///
  /// In de, this message translates to:
  /// **'Vollbild'**
  String get tourProfileFullscreen;

  /// No description provided for @tourProfileFullscreenText.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf ‚Vollbild‘. Mit zwei Fingern vergrößerst du die Kurve.'**
  String get tourProfileFullscreenText;

  /// No description provided for @tourProfileNote.
  ///
  /// In de, this message translates to:
  /// **'Alle Werte sind nur zur Anzeige.'**
  String get tourProfileNote;

  /// No description provided for @tourShareTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang teilen'**
  String get tourShareTitle;

  /// No description provided for @tourShareImage.
  ///
  /// In de, this message translates to:
  /// **'Bild erstellen'**
  String get tourShareImage;

  /// No description provided for @tourShareImageText.
  ///
  /// In de, this message translates to:
  /// **'Öffne einen Tauchgang und tippe oben auf das Teilen-Symbol.'**
  String get tourShareImageText;

  /// No description provided for @tourSharePhoto.
  ///
  /// In de, this message translates to:
  /// **'Eigenes Foto'**
  String get tourSharePhoto;

  /// No description provided for @tourSharePhotoText.
  ///
  /// In de, this message translates to:
  /// **'Wähle ein Foto als Hintergrund und schiebe die Karte mit den Tauchangaben an die richtige Stelle.'**
  String get tourSharePhotoText;

  /// No description provided for @tourShareSend.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get tourShareSend;

  /// No description provided for @tourShareSendText.
  ///
  /// In de, this message translates to:
  /// **'Du entscheidest, mit welcher App du das Bild verschickst.'**
  String get tourShareSendText;

  /// No description provided for @tourGearTitle.
  ///
  /// In de, this message translates to:
  /// **'Profil, Ausrüstung und Scheine'**
  String get tourGearTitle;

  /// No description provided for @tourGearAdd.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung'**
  String get tourGearAdd;

  /// No description provided for @tourGearAddText.
  ///
  /// In de, this message translates to:
  /// **'Trage deine Ausrüstung unter ‚Profil‘ ein.'**
  String get tourGearAddText;

  /// No description provided for @tourGearDefault.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get tourGearDefault;

  /// No description provided for @tourGearDefaultText.
  ///
  /// In de, this message translates to:
  /// **'Teile mit ‚Standard‘ kommen automatisch in neue Tauchgänge.'**
  String get tourGearDefaultText;

  /// No description provided for @tourGearWeight.
  ///
  /// In de, this message translates to:
  /// **'Blei'**
  String get tourGearWeight;

  /// No description provided for @tourGearWeightText.
  ///
  /// In de, this message translates to:
  /// **'Trage dein Blei beim Tauchgang ein. Beim nächsten Mal am selben Platz siehst du, wie viel es war.'**
  String get tourGearWeightText;

  /// No description provided for @tourGearPartners.
  ///
  /// In de, this message translates to:
  /// **'Tauchpartner'**
  String get tourGearPartners;

  /// No description provided for @tourGearPartnersText.
  ///
  /// In de, this message translates to:
  /// **'Trage beim Tauchgang ein, wer dabei war. Neue Personen legst du dort als Buddy oder Guide an.'**
  String get tourGearPartnersText;

  /// No description provided for @tourGearCerts.
  ///
  /// In de, this message translates to:
  /// **'Tauchscheine'**
  String get tourGearCerts;

  /// No description provided for @tourGearCertsText.
  ///
  /// In de, this message translates to:
  /// **'Speichere deine Brevets samt Kartenbild (z. B. aus der PADI-App) und Nummer offline unter ‚Profil‘ bei TAUCHSCHEINE.'**
  String get tourGearCertsText;

  /// No description provided for @tourSafeTitle.
  ///
  /// In de, this message translates to:
  /// **'Sichern, Export und Hilfe'**
  String get tourSafeTitle;

  /// No description provided for @tourSafeBackup.
  ///
  /// In de, this message translates to:
  /// **'Sichern'**
  String get tourSafeBackup;

  /// No description provided for @tourSafeBackupText.
  ///
  /// In de, this message translates to:
  /// **'Deine Daten liegen nur auf diesem Gerät. Tippe in den Einstellungen (Zahnrad unter ‚Profil‘) regelmäßig auf ‚Logbuch sichern‘.'**
  String get tourSafeBackupText;

  /// No description provided for @tourSafeRestore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get tourSafeRestore;

  /// No description provided for @tourSafeRestoreText.
  ///
  /// In de, this message translates to:
  /// **'Mit ‚Logbuch wiederherstellen‘ holst du eine Sicherung zurück, auch auf einem neuen Handy.'**
  String get tourSafeRestoreText;

  /// No description provided for @tourSafeExport.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get tourSafeExport;

  /// No description provided for @tourSafeExportText.
  ///
  /// In de, this message translates to:
  /// **'Mit ‚Logbuch exportieren‘ teilst du dein Logbuch als CSV-Tabelle oder im offenen UDDF-Format inkl. Tiefenprofilen.'**
  String get tourSafeExportText;

  /// No description provided for @tourSafeHelp.
  ///
  /// In de, this message translates to:
  /// **'Hilfe'**
  String get tourSafeHelp;

  /// No description provided for @tourSafeHelpText.
  ///
  /// In de, this message translates to:
  /// **'In den Einstellungen unter HILFE kannst du einen Fehler melden, eine Verbesserung vorschlagen oder diesen Rundgang noch einmal ansehen.'**
  String get tourSafeHelpText;

  /// No description provided for @logbookEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tauchgänge'**
  String get logbookEmptyTitle;

  /// No description provided for @logbookEmptyBody.
  ///
  /// In de, this message translates to:
  /// **'Importiere vom Tauchcomputer oder trage einen Tauchgang von Hand ein.'**
  String get logbookEmptyBody;

  /// No description provided for @logbookManualEntry.
  ///
  /// In de, this message translates to:
  /// **'Manuell eintragen'**
  String get logbookManualEntry;

  /// No description provided for @addDive.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang hinzufügen'**
  String get addDive;

  /// No description provided for @logbookLoadError.
  ///
  /// In de, this message translates to:
  /// **'Das Logbuch konnte nicht geladen werden.'**
  String get logbookLoadError;

  /// No description provided for @noSite.
  ///
  /// In de, this message translates to:
  /// **'Ohne Tauchplatz'**
  String get noSite;

  /// No description provided for @logbookTileDives.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Tauchgang} other{Tauchgänge}}'**
  String logbookTileDives(int count);

  /// No description provided for @logbookTileUnderwater.
  ///
  /// In de, this message translates to:
  /// **'unter Wasser'**
  String get logbookTileUnderwater;

  /// No description provided for @diveNumber.
  ///
  /// In de, this message translates to:
  /// **'#{number}'**
  String diveNumber(int number);

  /// No description provided for @diveNumberSpoken.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang {number}'**
  String diveNumberSpoken(int number);

  /// No description provided for @depthSpoken.
  ///
  /// In de, this message translates to:
  /// **'{depth} Meter'**
  String depthSpoken(String depth);

  /// No description provided for @feetSpoken.
  ///
  /// In de, this message translates to:
  /// **'{feet, plural, =1{1 Fuß} other{{feet} Fuß}}'**
  String feetSpoken(int feet);

  /// No description provided for @durationSpoken.
  ///
  /// In de, this message translates to:
  /// **'{minutes, plural, =1{1 Minute} other{{minutes} Minuten}}'**
  String durationSpoken(int minutes);

  /// No description provided for @sourceDiveComputer.
  ///
  /// In de, this message translates to:
  /// **'Tauchcomputer'**
  String get sourceDiveComputer;

  /// No description provided for @sourceFit.
  ///
  /// In de, this message translates to:
  /// **'Datei'**
  String get sourceFit;

  /// No description provided for @sourceAppleHealth.
  ///
  /// In de, this message translates to:
  /// **'Apple Watch'**
  String get sourceAppleHealth;

  /// No description provided for @sourceManual.
  ///
  /// In de, this message translates to:
  /// **'Von Hand'**
  String get sourceManual;

  /// No description provided for @sourceSpokenDiveComputer.
  ///
  /// In de, this message translates to:
  /// **'vom Tauchcomputer'**
  String get sourceSpokenDiveComputer;

  /// No description provided for @sourceSpokenFit.
  ///
  /// In de, this message translates to:
  /// **'aus einer Datei'**
  String get sourceSpokenFit;

  /// No description provided for @sourceSpokenAppleHealth.
  ///
  /// In de, this message translates to:
  /// **'von der Apple Watch'**
  String get sourceSpokenAppleHealth;

  /// No description provided for @sourceSpokenManual.
  ///
  /// In de, this message translates to:
  /// **'von Hand eingetragen'**
  String get sourceSpokenManual;

  /// No description provided for @diveDeleted.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang gelöscht.'**
  String get diveDeleted;

  /// No description provided for @detailEdit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get detailEdit;

  /// No description provided for @detailAddSite.
  ///
  /// In de, this message translates to:
  /// **'Tauchplatz hinzufügen'**
  String get detailAddSite;

  /// No description provided for @detailNotFound.
  ///
  /// In de, this message translates to:
  /// **'Diesen Tauchgang gibt es nicht mehr.'**
  String get detailNotFound;

  /// No description provided for @detailLoadError.
  ///
  /// In de, this message translates to:
  /// **'Der Tauchgang konnte nicht geladen werden.'**
  String get detailLoadError;

  /// No description provided for @diagnosticsReadError.
  ///
  /// In de, this message translates to:
  /// **'Das Protokoll konnte nicht gelesen werden.'**
  String get diagnosticsReadError;

  /// No description provided for @metricMaxDepth.
  ///
  /// In de, this message translates to:
  /// **'Max. Tiefe'**
  String get metricMaxDepth;

  /// No description provided for @metricDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get metricDuration;

  /// No description provided for @metricAvgDepth.
  ///
  /// In de, this message translates to:
  /// **'Ø-Tiefe'**
  String get metricAvgDepth;

  /// No description provided for @metricMinTemperature.
  ///
  /// In de, this message translates to:
  /// **'Wassertemp. min'**
  String get metricMinTemperature;

  /// No description provided for @metricPressure.
  ///
  /// In de, this message translates to:
  /// **'Druck'**
  String get metricPressure;

  /// No description provided for @metricSac.
  ///
  /// In de, this message translates to:
  /// **'Ø-SAC'**
  String get metricSac;

  /// No description provided for @metricGas.
  ///
  /// In de, this message translates to:
  /// **'Gas'**
  String get metricGas;

  /// No description provided for @metricWaterType.
  ///
  /// In de, this message translates to:
  /// **'Wassertyp'**
  String get metricWaterType;

  /// No description provided for @waterSalt.
  ///
  /// In de, this message translates to:
  /// **'Salzwasser'**
  String get waterSalt;

  /// No description provided for @waterFresh.
  ///
  /// In de, this message translates to:
  /// **'Süßwasser'**
  String get waterFresh;

  /// No description provided for @sacNeedsPressure.
  ///
  /// In de, this message translates to:
  /// **'Für den Luftverbrauch werden Flaschendruck und Flaschengröße benötigt.'**
  String get sacNeedsPressure;

  /// No description provided for @sacAddTankSize.
  ///
  /// In de, this message translates to:
  /// **'Flaschengröße eintragen'**
  String get sacAddTankSize;

  /// No description provided for @estimatedProfile.
  ///
  /// In de, this message translates to:
  /// **'Geschätztes Profil'**
  String get estimatedProfile;

  /// No description provided for @profileSemantics.
  ///
  /// In de, this message translates to:
  /// **'Tiefenprofil: max. {depth} nach {time}, Dauer {duration}'**
  String profileSemantics(String depth, String time, String duration);

  /// No description provided for @metricWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get metricWater;

  /// No description provided for @metricTank.
  ///
  /// In de, this message translates to:
  /// **'Flasche'**
  String get metricTank;

  /// No description provided for @sacMeasured.
  ///
  /// In de, this message translates to:
  /// **'gemessen'**
  String get sacMeasured;

  /// No description provided for @sacEstimatedFrom.
  ///
  /// In de, this message translates to:
  /// **'geschätzt aus {pressure}'**
  String sacEstimatedFrom(String pressure);

  /// No description provided for @chipTemperature.
  ///
  /// In de, this message translates to:
  /// **'Temperatur'**
  String get chipTemperature;

  /// No description provided for @chipAir.
  ///
  /// In de, this message translates to:
  /// **'Flaschendruck'**
  String get chipAir;

  /// No description provided for @chipAirEstimated.
  ///
  /// In de, this message translates to:
  /// **'Flaschendruck (geschätzt)'**
  String get chipAirEstimated;

  /// No description provided for @chipSac.
  ///
  /// In de, this message translates to:
  /// **'Luftverbrauch'**
  String get chipSac;

  /// No description provided for @chipLayersSpoken.
  ///
  /// In de, this message translates to:
  /// **'Ebenen im Diagramm'**
  String get chipLayersSpoken;

  /// No description provided for @profileAxesLimit.
  ///
  /// In de, this message translates to:
  /// **'Höchstens zwei Werte mit eigener Achse. „{name}“ ist jetzt aus.'**
  String profileAxesLimit(String name);

  /// No description provided for @valueTime.
  ///
  /// In de, this message translates to:
  /// **'Zeit'**
  String get valueTime;

  /// No description provided for @valueDepth.
  ///
  /// In de, this message translates to:
  /// **'Tiefe'**
  String get valueDepth;

  /// No description provided for @valueTemperature.
  ///
  /// In de, this message translates to:
  /// **'Temperatur'**
  String get valueTemperature;

  /// No description provided for @valueNdl.
  ///
  /// In de, this message translates to:
  /// **'NDL'**
  String get valueNdl;

  /// No description provided for @valueAmbient.
  ///
  /// In de, this message translates to:
  /// **'Umgebung'**
  String get valueAmbient;

  /// No description provided for @valueAirNow.
  ///
  /// In de, this message translates to:
  /// **'Luft jetzt'**
  String get valueAirNow;

  /// No description provided for @valueTankLeft.
  ///
  /// In de, this message translates to:
  /// **'Noch in der Flasche'**
  String get valueTankLeft;

  /// No description provided for @valueUsed.
  ///
  /// In de, this message translates to:
  /// **'Bisher verbraucht'**
  String get valueUsed;

  /// No description provided for @valueAbout.
  ///
  /// In de, this message translates to:
  /// **'ca. {value}'**
  String valueAbout(String value);

  /// No description provided for @airEstimateNote.
  ///
  /// In de, this message translates to:
  /// **'Luftwerte geschätzt aus Start- und Enddruck ({pressure}, {volume})'**
  String airEstimateNote(String pressure, String volume);

  /// No description provided for @airEnterPressure.
  ///
  /// In de, this message translates to:
  /// **'Start- und Enddruck eintragen'**
  String get airEnterPressure;

  /// No description provided for @profileDisclaimer.
  ///
  /// In de, this message translates to:
  /// **'Werte vom Tauchcomputer, nur zur Anzeige.'**
  String get profileDisclaimer;

  /// No description provided for @profileDisclaimerEstimated.
  ///
  /// In de, this message translates to:
  /// **'Werte vom Tauchcomputer, nur zur Anzeige. Luft ist geschätzt, weil kein Flaschendruck aufgezeichnet wurde.'**
  String get profileDisclaimerEstimated;

  /// No description provided for @profileShowTable.
  ///
  /// In de, this message translates to:
  /// **'Als Tabelle anzeigen'**
  String get profileShowTable;

  /// No description provided for @profileFullscreen.
  ///
  /// In de, this message translates to:
  /// **'Vollbild'**
  String get profileFullscreen;

  /// No description provided for @profileFullscreenClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get profileFullscreenClose;

  /// No description provided for @profileRange.
  ///
  /// In de, this message translates to:
  /// **'{from} – {to}'**
  String profileRange(String from, String to);

  /// No description provided for @profileTableTitle.
  ///
  /// In de, this message translates to:
  /// **'Minutenwerte'**
  String get profileTableTitle;

  /// No description provided for @tanksTitle.
  ///
  /// In de, this message translates to:
  /// **'Flaschen'**
  String get tanksTitle;

  /// No description provided for @tankNumber.
  ///
  /// In de, this message translates to:
  /// **'Flasche {number}'**
  String tankNumber(int number);

  /// No description provided for @eventsTitle.
  ///
  /// In de, this message translates to:
  /// **'Ereignisse'**
  String get eventsTitle;

  /// No description provided for @eventWarningSpoken.
  ///
  /// In de, this message translates to:
  /// **'Warnung: {event}'**
  String eventWarningSpoken(String event);

  /// No description provided for @equipmentDeletedSuffix.
  ///
  /// In de, this message translates to:
  /// **'(gelöscht)'**
  String get equipmentDeletedSuffix;

  /// No description provided for @eventGasChange.
  ///
  /// In de, this message translates to:
  /// **'Gaswechsel'**
  String get eventGasChange;

  /// No description provided for @eventAscent.
  ///
  /// In de, this message translates to:
  /// **'Aufstieg zu schnell'**
  String get eventAscent;

  /// No description provided for @eventSafetyStop.
  ///
  /// In de, this message translates to:
  /// **'Sicherheitsstopp'**
  String get eventSafetyStop;

  /// No description provided for @eventDeco.
  ///
  /// In de, this message translates to:
  /// **'Dekostopp'**
  String get eventDeco;

  /// No description provided for @eventDeepStop.
  ///
  /// In de, this message translates to:
  /// **'Tiefenstopp'**
  String get eventDeepStop;

  /// No description provided for @eventCeiling.
  ///
  /// In de, this message translates to:
  /// **'Deko-Grenze verletzt'**
  String get eventCeiling;

  /// No description provided for @eventViolation.
  ///
  /// In de, this message translates to:
  /// **'Grenzwert überschritten'**
  String get eventViolation;

  /// No description provided for @eventBookmark.
  ///
  /// In de, this message translates to:
  /// **'Markierung'**
  String get eventBookmark;

  /// No description provided for @eventSurface.
  ///
  /// In de, this message translates to:
  /// **'Aufgetaucht'**
  String get eventSurface;

  /// No description provided for @eventRbt.
  ///
  /// In de, this message translates to:
  /// **'Restgrundzeit'**
  String get eventRbt;

  /// No description provided for @eventAirTime.
  ///
  /// In de, this message translates to:
  /// **'Luftzeit'**
  String get eventAirTime;

  /// No description provided for @eventMaxDepth.
  ///
  /// In de, this message translates to:
  /// **'Maximaltiefe'**
  String get eventMaxDepth;

  /// No description provided for @eventDiveTime.
  ///
  /// In de, this message translates to:
  /// **'Tauchzeit'**
  String get eventDiveTime;

  /// No description provided for @eventWorkload.
  ///
  /// In de, this message translates to:
  /// **'Hohe Atemarbeit'**
  String get eventWorkload;

  /// No description provided for @eventTransmitter.
  ///
  /// In de, this message translates to:
  /// **'Sender-Warnung'**
  String get eventTransmitter;

  /// No description provided for @eventTissueLevel.
  ///
  /// In de, this message translates to:
  /// **'Gewebesättigung'**
  String get eventTissueLevel;

  /// No description provided for @eventHeading.
  ///
  /// In de, this message translates to:
  /// **'Kompass-Richtung'**
  String get eventHeading;

  /// No description provided for @eventFloor.
  ///
  /// In de, this message translates to:
  /// **'Tiefengrenze'**
  String get eventFloor;

  /// No description provided for @eventOlf.
  ///
  /// In de, this message translates to:
  /// **'Sauerstoffbelastung'**
  String get eventOlf;

  /// No description provided for @eventPo2.
  ///
  /// In de, this message translates to:
  /// **'Sauerstoff-Partialdruck'**
  String get eventPo2;

  /// No description provided for @eventRgbm.
  ///
  /// In de, this message translates to:
  /// **'RGBM-Warnung'**
  String get eventRgbm;

  /// No description provided for @eventUnknown.
  ///
  /// In de, this message translates to:
  /// **'Ereignis ({code})'**
  String eventUnknown(String code);

  /// No description provided for @notesTitle.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get notesTitle;

  /// No description provided for @ratingSpoken.
  ///
  /// In de, this message translates to:
  /// **'Bewertung: {stars} von 5 Sternen'**
  String ratingSpoken(int stars);

  /// No description provided for @deleteDialogTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang löschen?'**
  String get deleteDialogTitle;

  /// No description provided for @formNewTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang eintragen'**
  String get formNewTitle;

  /// No description provided for @formEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang bearbeiten'**
  String get formEditTitle;

  /// No description provided for @fieldSite.
  ///
  /// In de, this message translates to:
  /// **'Tauchplatz'**
  String get fieldSite;

  /// No description provided for @fieldDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get fieldDate;

  /// No description provided for @fieldStartTime.
  ///
  /// In de, this message translates to:
  /// **'Startzeit'**
  String get fieldStartTime;

  /// No description provided for @fieldDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer (min)'**
  String get fieldDuration;

  /// No description provided for @fieldMaxDepth.
  ///
  /// In de, this message translates to:
  /// **'Max. Tiefe (m)'**
  String get fieldMaxDepth;

  /// No description provided for @fieldMaxDepthImperial.
  ///
  /// In de, this message translates to:
  /// **'Max. Tiefe (ft)'**
  String get fieldMaxDepthImperial;

  /// No description provided for @fieldAvgDepth.
  ///
  /// In de, this message translates to:
  /// **'Ø-Tiefe (m)'**
  String get fieldAvgDepth;

  /// No description provided for @fieldAvgDepthImperial.
  ///
  /// In de, this message translates to:
  /// **'Ø-Tiefe (ft)'**
  String get fieldAvgDepthImperial;

  /// No description provided for @fieldTemperature.
  ///
  /// In de, this message translates to:
  /// **'Wassertemp. (°C)'**
  String get fieldTemperature;

  /// No description provided for @fieldTemperatureImperial.
  ///
  /// In de, this message translates to:
  /// **'Wassertemp. (°F)'**
  String get fieldTemperatureImperial;

  /// No description provided for @fieldTankVolume.
  ///
  /// In de, this message translates to:
  /// **'Flasche (l)'**
  String get fieldTankVolume;

  /// No description provided for @fieldTankVolumeImperial.
  ///
  /// In de, this message translates to:
  /// **'Flasche (cuft)'**
  String get fieldTankVolumeImperial;

  /// No description provided for @fieldWorkingPressure.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsdruck (psi)'**
  String get fieldWorkingPressure;

  /// No description provided for @fieldStartPressure.
  ///
  /// In de, this message translates to:
  /// **'Startdruck (bar)'**
  String get fieldStartPressure;

  /// No description provided for @fieldStartPressureImperial.
  ///
  /// In de, this message translates to:
  /// **'Startdruck (psi)'**
  String get fieldStartPressureImperial;

  /// No description provided for @fieldEndPressure.
  ///
  /// In de, this message translates to:
  /// **'Enddruck (bar)'**
  String get fieldEndPressure;

  /// No description provided for @fieldEndPressureImperial.
  ///
  /// In de, this message translates to:
  /// **'Enddruck (psi)'**
  String get fieldEndPressureImperial;

  /// No description provided for @fieldO2.
  ///
  /// In de, this message translates to:
  /// **'O₂ (%)'**
  String get fieldO2;

  /// No description provided for @fieldWaterType.
  ///
  /// In de, this message translates to:
  /// **'Wassertyp'**
  String get fieldWaterType;

  /// No description provided for @fieldNotes.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get fieldNotes;

  /// No description provided for @fieldRating.
  ///
  /// In de, this message translates to:
  /// **'Bewertung'**
  String get fieldRating;

  /// No description provided for @ratingStars.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stern} other{{count} Sterne}}'**
  String ratingStars(int count);

  /// Label of a required form field
  ///
  /// In de, this message translates to:
  /// **'{label} *'**
  String requiredField(String label);

  /// No description provided for @discardTitle.
  ///
  /// In de, this message translates to:
  /// **'Änderungen verwerfen?'**
  String get discardTitle;

  /// No description provided for @discard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get discard;

  /// No description provided for @keepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get keepEditing;

  /// No description provided for @errorRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ausfüllen.'**
  String get errorRequired;

  /// No description provided for @errorNotANumber.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib eine Zahl ein.'**
  String get errorNotANumber;

  /// No description provided for @errorDateInFuture.
  ///
  /// In de, this message translates to:
  /// **'Das Datum darf nicht in der Zukunft liegen.'**
  String get errorDateInFuture;

  /// No description provided for @errorDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer muss zwischen 1 und 1.440 min liegen.'**
  String get errorDuration;

  /// No description provided for @errorDepth.
  ///
  /// In de, this message translates to:
  /// **'Tiefe muss zwischen 0 und 350 m liegen.'**
  String get errorDepth;

  /// No description provided for @errorDepthImperial.
  ///
  /// In de, this message translates to:
  /// **'Tiefe muss zwischen 0 und 1.148 ft liegen.'**
  String get errorDepthImperial;

  /// No description provided for @errorAvgDepthAboveMax.
  ///
  /// In de, this message translates to:
  /// **'Die Ø-Tiefe darf nicht größer als die max. Tiefe sein.'**
  String get errorAvgDepthAboveMax;

  /// No description provided for @errorTemperature.
  ///
  /// In de, this message translates to:
  /// **'Temperatur muss zwischen −5 und 45 °C liegen.'**
  String get errorTemperature;

  /// No description provided for @errorTemperatureImperial.
  ///
  /// In de, this message translates to:
  /// **'Temperatur muss zwischen 23 und 113 °F liegen.'**
  String get errorTemperatureImperial;

  /// No description provided for @errorVolume.
  ///
  /// In de, this message translates to:
  /// **'Die Flaschengröße muss zwischen 0 und 30 l liegen.'**
  String get errorVolume;

  /// No description provided for @errorVolumeImperial.
  ///
  /// In de, this message translates to:
  /// **'Flaschengröße und Arbeitsdruck passen nicht zusammen.'**
  String get errorVolumeImperial;

  /// No description provided for @errorVolumeNotPositive.
  ///
  /// In de, this message translates to:
  /// **'Die Flaschengröße muss größer als 0 sein.'**
  String get errorVolumeNotPositive;

  /// No description provided for @errorWorkingPressure.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsdruck muss zwischen 1 und 5.801 psi liegen.'**
  String get errorWorkingPressure;

  /// No description provided for @errorPressure.
  ///
  /// In de, this message translates to:
  /// **'Druck muss zwischen 0 und 400 bar liegen.'**
  String get errorPressure;

  /// No description provided for @errorPressureImperial.
  ///
  /// In de, this message translates to:
  /// **'Druck muss zwischen 0 und 5.801 psi liegen.'**
  String get errorPressureImperial;

  /// No description provided for @errorEndPressure.
  ///
  /// In de, this message translates to:
  /// **'Der Enddruck muss kleiner als der Startdruck sein.'**
  String get errorEndPressure;

  /// No description provided for @errorO2.
  ///
  /// In de, this message translates to:
  /// **'Der O₂-Anteil muss zwischen 1 und 100 % liegen.'**
  String get errorO2;

  /// No description provided for @errorWeight.
  ///
  /// In de, this message translates to:
  /// **'Blei muss zwischen 0 und 40 kg liegen.'**
  String get errorWeight;

  /// No description provided for @errorWeightImperial.
  ///
  /// In de, this message translates to:
  /// **'Blei muss zwischen 0 und 88 lb liegen.'**
  String get errorWeightImperial;

  /// No description provided for @importSourceComputer.
  ///
  /// In de, this message translates to:
  /// **'Tauchcomputer'**
  String get importSourceComputer;

  /// No description provided for @importSourceComputerHint.
  ///
  /// In de, this message translates to:
  /// **'Per Bluetooth übertragen'**
  String get importSourceComputerHint;

  /// No description provided for @importSourceFit.
  ///
  /// In de, this message translates to:
  /// **'FIT-Datei'**
  String get importSourceFit;

  /// No description provided for @importSourceFitHint.
  ///
  /// In de, this message translates to:
  /// **'Datei aus der Suunto-App oder Garmin'**
  String get importSourceFitHint;

  /// No description provided for @importSourceHealth.
  ///
  /// In de, this message translates to:
  /// **'Apple Health'**
  String get importSourceHealth;

  /// No description provided for @importSourceHealthHint.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge der Apple Watch'**
  String get importSourceHealthHint;

  /// No description provided for @importComingSoon.
  ///
  /// In de, this message translates to:
  /// **'Kommt mit einem der nächsten Updates.'**
  String get importComingSoon;

  /// No description provided for @btOff.
  ///
  /// In de, this message translates to:
  /// **'Bluetooth ist ausgeschaltet.'**
  String get btOff;

  /// No description provided for @btTurnOn.
  ///
  /// In de, this message translates to:
  /// **'Bluetooth einschalten'**
  String get btTurnOn;

  /// No description provided for @btTurnOnIos.
  ///
  /// In de, this message translates to:
  /// **'Schalte Bluetooth im Kontrollzentrum ein.'**
  String get btTurnOnIos;

  /// No description provided for @btExplain.
  ///
  /// In de, this message translates to:
  /// **'DiveDown braucht Bluetooth, um Tauchgänge von deinem Tauchcomputer zu laden. Es werden keine anderen Geräte gespeichert.'**
  String get btExplain;

  /// No description provided for @btContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get btContinue;

  /// No description provided for @btDenied.
  ///
  /// In de, this message translates to:
  /// **'Ohne Bluetooth-Berechtigung kann DiveDown keine Tauchcomputer finden.'**
  String get btDenied;

  /// No description provided for @btOpenSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get btOpenSettings;

  /// No description provided for @scanPairHintEonCore.
  ///
  /// In de, this message translates to:
  /// **'Aktiviere Bluetooth am Tauchcomputer: EON Core → Einstellungen → Verbindungen → Koppeln.'**
  String get scanPairHintEonCore;

  /// No description provided for @scanHintSuuntoWatch.
  ///
  /// In de, this message translates to:
  /// **'Suunto Ocean und Nautic (experimentell): Schließe die Suunto-App ganz und bewege die Uhr kurz.'**
  String get scanHintSuuntoWatch;

  /// No description provided for @scanRunning.
  ///
  /// In de, this message translates to:
  /// **'Suche nach Tauchcomputern …'**
  String get scanRunning;

  /// No description provided for @scanStop.
  ///
  /// In de, this message translates to:
  /// **'Stopp'**
  String get scanStop;

  /// No description provided for @scanAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut suchen'**
  String get scanAgain;

  /// No description provided for @scanNothing.
  ///
  /// In de, this message translates to:
  /// **'Kein Tauchcomputer gefunden.'**
  String get scanNothing;

  /// No description provided for @scanCheckBluetooth.
  ///
  /// In de, this message translates to:
  /// **'Ist Bluetooth am Tauchcomputer aktiv?'**
  String get scanCheckBluetooth;

  /// No description provided for @scanCheckDistance.
  ///
  /// In de, this message translates to:
  /// **'Liegt der Tauchcomputer nah am Handy?'**
  String get scanCheckDistance;

  /// No description provided for @scanCheckSuuntoApp.
  ///
  /// In de, this message translates to:
  /// **'Schließe die Suunto-App ganz. Sie hält sonst die Verbindung zum EON Core, auch im Hintergrund.'**
  String get scanCheckSuuntoApp;

  /// No description provided for @scanCheckSuuntoWatch.
  ///
  /// In de, this message translates to:
  /// **'Suunto Ocean oder Nautic: Ist die Uhr mit einem anderen Handy verbunden? Schalte dort Bluetooth aus.'**
  String get scanCheckSuuntoWatch;

  /// No description provided for @scanKnown.
  ///
  /// In de, this message translates to:
  /// **'Bekannt'**
  String get scanKnown;

  /// No description provided for @scanExperimental.
  ///
  /// In de, this message translates to:
  /// **'Experimentell: Prüfe die Tauchgänge nach der Übertragung.'**
  String get scanExperimental;

  /// No description provided for @scanUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Dieses Modell wird nicht direkt unterstützt.'**
  String get scanUnsupported;

  /// No description provided for @scanUseFit.
  ///
  /// In de, this message translates to:
  /// **'Nutze den Import per FIT-Datei.'**
  String get scanUseFit;

  /// No description provided for @scanFitGuide.
  ///
  /// In de, this message translates to:
  /// **'Zur FIT-Anleitung'**
  String get scanFitGuide;

  /// No description provided for @fitGuideTitle.
  ///
  /// In de, this message translates to:
  /// **'So exportierst du aus der Suunto-App'**
  String get fitGuideTitle;

  /// No description provided for @fitGuideSteps.
  ///
  /// In de, this message translates to:
  /// **'1. Öffne die Suunto-App und wähle den Tauchgang.\n2. Tippe auf ⋯ → ‚Exportieren‘ bzw. ‚Teilen‘ und wähle FIT.\n3. Wähle DiveDown oder speichere die Datei und öffne sie hier.'**
  String get fitGuideSteps;

  /// No description provided for @ok.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @transferConnecting.
  ///
  /// In de, this message translates to:
  /// **'Verbinde mit {name} …'**
  String transferConnecting(String name);

  /// No description provided for @transferFound.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 neuer Tauchgang gefunden …} other{{count} neue Tauchgänge gefunden …}}'**
  String transferFound(int count);

  /// No description provided for @transferKeepClose.
  ///
  /// In de, this message translates to:
  /// **'Halte den Tauchcomputer in der Nähe. Das kann einige Minuten dauern.'**
  String get transferKeepClose;

  /// No description provided for @transferWatchDuration.
  ///
  /// In de, this message translates to:
  /// **'Lass die Uhr neben dem Handy und DiveDown geöffnet. Bei vielen Tauchgängen kann es über 30 Minuten dauern.'**
  String get transferWatchDuration;

  /// No description provided for @transferWatchCode.
  ///
  /// In de, this message translates to:
  /// **'Fragt das Handy nach einem Code, gib den Code ein, den die Uhr zeigt. Öffne währenddessen nicht die Suunto-App.'**
  String get transferWatchCode;

  /// No description provided for @transferUpToDate.
  ///
  /// In de, this message translates to:
  /// **'Alles auf dem neuesten Stand. Keine neuen Tauchgänge auf dem Tauchcomputer.'**
  String get transferUpToDate;

  /// No description provided for @transferDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get transferDone;

  /// No description provided for @transferLost.
  ///
  /// In de, this message translates to:
  /// **'Die Verbindung wurde unterbrochen.'**
  String get transferLost;

  /// No description provided for @transferPairingFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Kopplung mit dem Tauchcomputer hat nicht geklappt.'**
  String get transferPairingFailed;

  /// No description provided for @transferPairingHint.
  ///
  /// In de, this message translates to:
  /// **'Verbinde noch einmal und gib den Code ein, den der Tauchcomputer zeigt. Klappt es wieder nicht, entferne ihn in den Bluetooth-Einstellungen des Handys und versuche es erneut. Eine Suunto-Uhr musst du danach vielleicht auch in der Suunto-App neu koppeln.'**
  String get transferPairingHint;

  /// No description provided for @transferPartial.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tauchgang wurde übertragen.} other{{count} Tauchgänge wurden übertragen.}}'**
  String transferPartial(int count);

  /// No description provided for @transferCheckReceived.
  ///
  /// In de, this message translates to:
  /// **'Übertragene prüfen'**
  String get transferCheckReceived;

  /// No description provided for @transferReconnect.
  ///
  /// In de, this message translates to:
  /// **'Erneut verbinden'**
  String get transferReconnect;

  /// No description provided for @transferCancelled.
  ///
  /// In de, this message translates to:
  /// **'Übertragung abgebrochen.'**
  String get transferCancelled;

  /// No description provided for @transferFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Übertragung ist fehlgeschlagen.'**
  String get transferFailed;

  /// No description provided for @errorCode.
  ///
  /// In de, this message translates to:
  /// **'Fehlercode: {code}'**
  String errorCode(String code);

  /// No description provided for @pinTitle.
  ///
  /// In de, this message translates to:
  /// **'Code eingeben'**
  String get pinTitle;

  /// No description provided for @pinBody.
  ///
  /// In de, this message translates to:
  /// **'{name} (••{id}) fragt nach einem Code. Gib den Code ein, der auf dem Tauchcomputer angezeigt wird.'**
  String pinBody(String name, String id);

  /// No description provided for @pinField.
  ///
  /// In de, this message translates to:
  /// **'Code'**
  String get pinField;

  /// No description provided for @pinConfirm.
  ///
  /// In de, this message translates to:
  /// **'Bestätigen'**
  String get pinConfirm;

  /// No description provided for @pinTimeout.
  ///
  /// In de, this message translates to:
  /// **'Zeit abgelaufen. Bitte erneut verbinden.'**
  String get pinTimeout;

  /// No description provided for @serialTitle.
  ///
  /// In de, this message translates to:
  /// **'Andere Seriennummer'**
  String get serialTitle;

  /// No description provided for @serialBody.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät meldet eine andere Seriennummer als dein gespeicherter ‚{product}‘. Wenn du das Gerät nicht kennst, brich ab.'**
  String serialBody(String product);

  /// No description provided for @serialUseAsNew.
  ///
  /// In de, this message translates to:
  /// **'Als neues Gerät verwenden'**
  String get serialUseAsNew;

  /// No description provided for @previewSourceComputer.
  ///
  /// In de, this message translates to:
  /// **'Vom Tauchcomputer: {name}'**
  String previewSourceComputer(String name);

  /// No description provided for @previewSimilar.
  ///
  /// In de, this message translates to:
  /// **'Ähnlicher Tauchgang vorhanden ({date}, {depth}, {duration})'**
  String previewSimilar(String date, String depth, String duration);

  /// No description provided for @previewSimilarInList.
  ///
  /// In de, this message translates to:
  /// **'Ähnlicher Tauchgang in dieser Liste'**
  String get previewSimilarInList;

  /// No description provided for @previewSimilarPlain.
  ///
  /// In de, this message translates to:
  /// **'Ähnlicher Tauchgang vorhanden'**
  String get previewSimilarPlain;

  /// No description provided for @previewSameIdOtherData.
  ///
  /// In de, this message translates to:
  /// **'Gleiche Kennung, aber abweichende Daten'**
  String get previewSameIdOtherData;

  /// No description provided for @previewValuesRemoved.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Bei 1 Tauchgang wurden unplausible Messwerte entfernt.} other{Bei {count} Tauchgängen wurden unplausible Messwerte entfernt.}}'**
  String previewValuesRemoved(int count);

  /// No description provided for @previewAlreadyThere.
  ///
  /// In de, this message translates to:
  /// **'Bereits im Logbuch'**
  String get previewAlreadyThere;

  /// No description provided for @previewRejected.
  ///
  /// In de, this message translates to:
  /// **'Unplausible Werte, kann nicht importiert werden.'**
  String get previewRejected;

  /// No description provided for @previewImport.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tauchgang importieren} other{{count} Tauchgänge importieren}}'**
  String previewImport(int count);

  /// No description provided for @previewNothing.
  ///
  /// In de, this message translates to:
  /// **'Nichts ausgewählt'**
  String get previewNothing;

  /// No description provided for @lastUsed.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt: {product}, {when}'**
  String lastUsed(String product, String when);

  /// No description provided for @lastUsedToday.
  ///
  /// In de, this message translates to:
  /// **'heute'**
  String get lastUsedToday;

  /// No description provided for @lastUsedYesterday.
  ///
  /// In de, this message translates to:
  /// **'gestern'**
  String get lastUsedYesterday;

  /// No description provided for @lastUsedDaysAgo.
  ///
  /// In de, this message translates to:
  /// **'vor {days} Tagen'**
  String lastUsedDaysAgo(int days);

  /// No description provided for @previewSetSite.
  ///
  /// In de, this message translates to:
  /// **'Tauchplatz für Ausgewählte setzen'**
  String get previewSetSite;

  /// No description provided for @previewSiteTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Tauchplatz für 1 Tauchgang} other{Tauchplatz für {count} Tauchgänge}}'**
  String previewSiteTitle(int count);

  /// No description provided for @previewSiteApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get previewSiteApply;

  /// No description provided for @previewSiteRemove.
  ///
  /// In de, this message translates to:
  /// **'Tauchplatz entfernen'**
  String get previewSiteRemove;

  /// No description provided for @previewCompare.
  ///
  /// In de, this message translates to:
  /// **'Vergleichen'**
  String get previewCompare;

  /// No description provided for @compareTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge vergleichen'**
  String get compareTitle;

  /// No description provided for @compareRowSpoken.
  ///
  /// In de, this message translates to:
  /// **'{label}: Neu {fresh}, Im Logbuch {stored}'**
  String compareRowSpoken(String label, String fresh, String stored);

  /// No description provided for @compareRowDiffers.
  ///
  /// In de, this message translates to:
  /// **'{row}, abweichend'**
  String compareRowDiffers(String row);

  /// No description provided for @compareValueMissing.
  ///
  /// In de, this message translates to:
  /// **'ohne Angabe'**
  String get compareValueMissing;

  /// No description provided for @compareChartSpoken.
  ///
  /// In de, this message translates to:
  /// **'Profile im Vergleich. Neu: max. {freshDepth}, Dauer {freshDuration}. Im Logbuch: max. {storedDepth}, Dauer {storedDuration}.'**
  String compareChartSpoken(
    String freshDepth,
    String freshDuration,
    String storedDepth,
    String storedDuration,
  );

  /// No description provided for @compareNew.
  ///
  /// In de, this message translates to:
  /// **'Neu'**
  String get compareNew;

  /// No description provided for @compareStored.
  ///
  /// In de, this message translates to:
  /// **'Im Logbuch'**
  String get compareStored;

  /// No description provided for @compareSource.
  ///
  /// In de, this message translates to:
  /// **'Quelle'**
  String get compareSource;

  /// No description provided for @compareImport.
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get compareImport;

  /// No description provided for @compareSkip.
  ///
  /// In de, this message translates to:
  /// **'Nicht importieren'**
  String get compareSkip;

  /// No description provided for @importedSnack.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Tauchgang importiert} other{{count} Tauchgänge importiert}}'**
  String importedSnack(int count);

  /// No description provided for @importNotSaved.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 konnte} other{{count} konnten}} nicht gespeichert werden.'**
  String importNotSaved(int count);

  /// No description provided for @fitReading.
  ///
  /// In de, this message translates to:
  /// **'Datei wird gelesen …'**
  String get fitReading;

  /// No description provided for @fitTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist zu groß (max. 10 MB).'**
  String get fitTooLarge;

  /// No description provided for @fitUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei konnte nicht gelesen werden. Ist es eine FIT-Datei aus der Suunto- oder Garmin-App?'**
  String get fitUnreadable;

  /// No description provided for @fitNoDive.
  ///
  /// In de, this message translates to:
  /// **'Die Datei enthält keinen Tauchgang (sondern z. B. Laufen oder Radfahren).'**
  String get fitNoDive;

  /// No description provided for @fitTimeout.
  ///
  /// In de, this message translates to:
  /// **'Das Lesen hat zu lange gedauert. Die Datei ist möglicherweise beschädigt.'**
  String get fitTimeout;

  /// Shown above every file preview and error; the name is only shown, never used as a path
  ///
  /// In de, this message translates to:
  /// **'Aus Datei: {name}'**
  String previewSourceFile(String name);

  /// No description provided for @settingsSectionEquipment.
  ///
  /// In de, this message translates to:
  /// **'AUSRÜSTUNG'**
  String get settingsSectionEquipment;

  /// No description provided for @equipmentEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ausrüstung. Standard-Teile werden neuen Tauchgängen automatisch zugeordnet.'**
  String get equipmentEmpty;

  /// No description provided for @equipmentAdd.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung hinzufügen'**
  String get equipmentAdd;

  /// No description provided for @equipmentEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung bearbeiten'**
  String get equipmentEditTitle;

  /// No description provided for @equipmentKindField.
  ///
  /// In de, this message translates to:
  /// **'Art'**
  String get equipmentKindField;

  /// No description provided for @equipmentNameField.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get equipmentNameField;

  /// No description provided for @equipmentNameHint.
  ///
  /// In de, this message translates to:
  /// **'Scubapro Hydros Pro'**
  String get equipmentNameHint;

  /// No description provided for @equipmentNotesField.
  ///
  /// In de, this message translates to:
  /// **'Notiz'**
  String get equipmentNotesField;

  /// No description provided for @equipmentDefault.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get equipmentDefault;

  /// No description provided for @equipmentDefaultHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Tauchgänge bekommen dieses Teil automatisch.'**
  String get equipmentDefaultHint;

  /// No description provided for @equipmentNameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Bezeichnung eingeben.'**
  String get equipmentNameMissing;

  /// No description provided for @equipmentKindMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Art wählen.'**
  String get equipmentKindMissing;

  /// No description provided for @equipmentDeleteQuestion.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen? Bei bisherigen Tauchgängen bleibt es eingetragen.'**
  String equipmentDeleteQuestion(String name);

  /// No description provided for @equipmentKindSuit.
  ///
  /// In de, this message translates to:
  /// **'Anzug'**
  String get equipmentKindSuit;

  /// No description provided for @equipmentKindBcd.
  ///
  /// In de, this message translates to:
  /// **'Jacket'**
  String get equipmentKindBcd;

  /// No description provided for @equipmentKindRegulator.
  ///
  /// In de, this message translates to:
  /// **'Atemregler'**
  String get equipmentKindRegulator;

  /// No description provided for @equipmentKindComputer.
  ///
  /// In de, this message translates to:
  /// **'Tauchcomputer'**
  String get equipmentKindComputer;

  /// No description provided for @equipmentKindTank.
  ///
  /// In de, this message translates to:
  /// **'Flasche'**
  String get equipmentKindTank;

  /// No description provided for @equipmentKindMask.
  ///
  /// In de, this message translates to:
  /// **'Maske'**
  String get equipmentKindMask;

  /// No description provided for @equipmentKindFins.
  ///
  /// In de, this message translates to:
  /// **'Flossen'**
  String get equipmentKindFins;

  /// No description provided for @equipmentKindLight.
  ///
  /// In de, this message translates to:
  /// **'Lampe'**
  String get equipmentKindLight;

  /// No description provided for @equipmentKindOther.
  ///
  /// In de, this message translates to:
  /// **'Sonstiges'**
  String get equipmentKindOther;

  /// No description provided for @fieldWeight.
  ///
  /// In de, this message translates to:
  /// **'Blei (kg)'**
  String get fieldWeight;

  /// No description provided for @fieldWeightImperial.
  ///
  /// In de, this message translates to:
  /// **'Blei (lb)'**
  String get fieldWeightImperial;

  /// No description provided for @weightLastAt.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt bei {site}: {weight}'**
  String weightLastAt(String site, String weight);

  /// No description provided for @weightApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get weightApply;

  /// No description provided for @fieldEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung'**
  String get fieldEquipment;

  /// No description provided for @equipmentNoneInForm.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Ausrüstung. Lege sie im Profil an.'**
  String get equipmentNoneInForm;

  /// No description provided for @equipmentCreateLink.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung anlegen'**
  String get equipmentCreateLink;

  /// No description provided for @detailWeight.
  ///
  /// In de, this message translates to:
  /// **'Blei'**
  String get detailWeight;

  /// No description provided for @importedNew.
  ///
  /// In de, this message translates to:
  /// **'Neu'**
  String get importedNew;

  /// No description provided for @importedNewSemantics.
  ///
  /// In de, this message translates to:
  /// **'Neu importiert'**
  String get importedNewSemantics;

  /// No description provided for @feedbackBugEntry.
  ///
  /// In de, this message translates to:
  /// **'Fehler melden'**
  String get feedbackBugEntry;

  /// No description provided for @feedbackIdeaEntry.
  ///
  /// In de, this message translates to:
  /// **'Verbesserung vorschlagen'**
  String get feedbackIdeaEntry;

  /// No description provided for @feedbackBugField.
  ///
  /// In de, this message translates to:
  /// **'Was ist passiert?'**
  String get feedbackBugField;

  /// No description provided for @feedbackBugHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Beim Übertragen vom EON Core bricht die App nach drei Tauchgängen ab.'**
  String get feedbackBugHint;

  /// No description provided for @feedbackBugMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte beschreibe kurz, was passiert ist.'**
  String get feedbackBugMissing;

  /// No description provided for @feedbackIdeaField.
  ///
  /// In de, this message translates to:
  /// **'Deine Idee'**
  String get feedbackIdeaField;

  /// No description provided for @feedbackIdeaHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Ich würde gern die Sichtweite pro Tauchgang eintragen.'**
  String get feedbackIdeaHint;

  /// No description provided for @feedbackIdeaMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte beschreibe deine Idee kurz.'**
  String get feedbackIdeaMissing;

  /// No description provided for @feedbackAttachLog.
  ///
  /// In de, this message translates to:
  /// **'Diagnose-Protokoll anhängen'**
  String get feedbackAttachLog;

  /// No description provided for @feedbackAttachLogHint.
  ///
  /// In de, this message translates to:
  /// **'Enthält keine Orte, Namen oder Gesundheitswerte.'**
  String get feedbackAttachLogHint;

  /// No description provided for @feedbackViewLog.
  ///
  /// In de, this message translates to:
  /// **'Protokoll ansehen'**
  String get feedbackViewLog;

  /// No description provided for @feedbackPrepare.
  ///
  /// In de, this message translates to:
  /// **'Mail vorbereiten'**
  String get feedbackPrepare;

  /// No description provided for @feedbackPrepareNote.
  ///
  /// In de, this message translates to:
  /// **'Deine Mail-App öffnet sich mit der Nachricht an {address}. Gesendet wird erst, wenn du dort auf Senden tippst.'**
  String feedbackPrepareNote(String address);

  /// No description provided for @feedbackNoMailTitle.
  ///
  /// In de, this message translates to:
  /// **'Keine Mail-App gefunden'**
  String get feedbackNoMailTitle;

  /// No description provided for @feedbackNoMailBody.
  ///
  /// In de, this message translates to:
  /// **'Schreib an {address}.'**
  String feedbackNoMailBody(String address);

  /// No description provided for @feedbackCopyAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopieren'**
  String get feedbackCopyAddress;

  /// No description provided for @feedbackAddressCopied.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopiert'**
  String get feedbackAddressCopied;

  /// No description provided for @feedbackClose.
  ///
  /// In de, this message translates to:
  /// **'Schließen'**
  String get feedbackClose;

  /// No description provided for @healthIntro.
  ///
  /// In de, this message translates to:
  /// **'DiveDown liest Tauchgänge deiner Apple Watch aus Apple Health: Tiefe, Wassertemperatur und Puls. DiveDown schreibt nichts in Apple Health.'**
  String get healthIntro;

  /// No description provided for @healthDepthLimit.
  ///
  /// In de, this message translates to:
  /// **'Apple Health erfasst Tiefen nur bis ca. 40 m.'**
  String get healthDepthLimit;

  /// No description provided for @healthDepthLimitImperial.
  ///
  /// In de, this message translates to:
  /// **'Apple Health erfasst Tiefen nur bis ca. 130 ft.'**
  String get healthDepthLimitImperial;

  /// No description provided for @healthPeriodTitle.
  ///
  /// In de, this message translates to:
  /// **'ZEITRAUM'**
  String get healthPeriodTitle;

  /// No description provided for @healthPeriodSince.
  ///
  /// In de, this message translates to:
  /// **'Seit letztem Import (ab {date})'**
  String healthPeriodSince(String date);

  /// No description provided for @healthPeriodYear.
  ///
  /// In de, this message translates to:
  /// **'Letzte 12 Monate'**
  String get healthPeriodYear;

  /// No description provided for @healthSearch.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge suchen'**
  String get healthSearch;

  /// No description provided for @healthSearching.
  ///
  /// In de, this message translates to:
  /// **'Suche in Apple Health …'**
  String get healthSearching;

  /// No description provided for @healthNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Tauchgänge im gewählten Zeitraum gefunden.'**
  String get healthNone;

  /// No description provided for @healthNoneHint.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge werden von der Apple Watch Ultra mit der App „Tiefe“ oder einer Tauch-App aufgezeichnet.'**
  String get healthNoneHint;

  /// No description provided for @healthNoneAccess.
  ///
  /// In de, this message translates to:
  /// **'Fehlt der Zugriff? Erlaube ihn in der Health-App → Profil → Apps → DiveDown.'**
  String get healthNoneAccess;

  /// No description provided for @healthNeedsNewerIos.
  ///
  /// In de, this message translates to:
  /// **'Benötigt iOS 17 oder neuer.'**
  String get healthNeedsNewerIos;

  /// No description provided for @healthFailed.
  ///
  /// In de, this message translates to:
  /// **'Apple Health konnte nicht gelesen werden.'**
  String get healthFailed;

  /// No description provided for @healthSkippedNoDepth.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Training ohne Tiefe übersprungen.} other{{count} Trainings ohne Tiefe übersprungen.}}'**
  String healthSkippedNoDepth(int count);

  /// No description provided for @previewSourceHealth.
  ///
  /// In de, this message translates to:
  /// **'Aus Apple Health'**
  String get previewSourceHealth;

  /// No description provided for @chipPulse.
  ///
  /// In de, this message translates to:
  /// **'Puls'**
  String get chipPulse;

  /// No description provided for @valuePulse.
  ///
  /// In de, this message translates to:
  /// **'Puls'**
  String get valuePulse;

  /// No description provided for @statsTitle.
  ///
  /// In de, this message translates to:
  /// **'Statistik'**
  String get statsTitle;

  /// No description provided for @statsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.'**
  String get statsEmpty;

  /// No description provided for @statsRecords.
  ///
  /// In de, this message translates to:
  /// **'REKORDE'**
  String get statsRecords;

  /// No description provided for @statsDeepest.
  ///
  /// In de, this message translates to:
  /// **'Tiefster Tauchgang'**
  String get statsDeepest;

  /// No description provided for @statsLongest.
  ///
  /// In de, this message translates to:
  /// **'Längster Tauchgang'**
  String get statsLongest;

  /// No description provided for @statsColdest.
  ///
  /// In de, this message translates to:
  /// **'Kältestes Wasser'**
  String get statsColdest;

  /// No description provided for @statsCountries.
  ///
  /// In de, this message translates to:
  /// **'Länder'**
  String get statsCountries;

  /// No description provided for @statsDiveRef.
  ///
  /// In de, this message translates to:
  /// **'#{number} · {site}'**
  String statsDiveRef(String number, String site);

  /// No description provided for @statsPerYear.
  ///
  /// In de, this message translates to:
  /// **'PRO JAHR'**
  String get statsPerYear;

  /// No description provided for @statsYearSpoken.
  ///
  /// In de, this message translates to:
  /// **'{year}: {count, plural, =1{1 Tauchgang} other{{count} Tauchgänge}}'**
  String statsYearSpoken(String year, int count);

  /// No description provided for @statsSites.
  ///
  /// In de, this message translates to:
  /// **'TAUCHPLÄTZE'**
  String get statsSites;

  /// No description provided for @statsTimes.
  ///
  /// In de, this message translates to:
  /// **'{count}×'**
  String statsTimes(int count);

  /// No description provided for @statsAir.
  ///
  /// In de, this message translates to:
  /// **'LUFTVERBRAUCH'**
  String get statsAir;

  /// No description provided for @statsAirLine.
  ///
  /// In de, this message translates to:
  /// **'Ø {average} · zuletzt {latest}'**
  String statsAirLine(String average, String latest);

  /// No description provided for @statsAirNone.
  ///
  /// In de, this message translates to:
  /// **'Für den Verlauf braucht es mindestens zwei Tauchgänge mit Flaschendruck und Flaschengröße.'**
  String get statsAirNone;

  /// No description provided for @fieldVisibility.
  ///
  /// In de, this message translates to:
  /// **'Sichtweite'**
  String get fieldVisibility;

  /// No description provided for @visibilityPoor.
  ///
  /// In de, this message translates to:
  /// **'schlecht (< 5 m)'**
  String get visibilityPoor;

  /// No description provided for @visibilityPoorImperial.
  ///
  /// In de, this message translates to:
  /// **'schlecht (< 15 ft)'**
  String get visibilityPoorImperial;

  /// No description provided for @visibilityModerate.
  ///
  /// In de, this message translates to:
  /// **'mittel (5–10 m)'**
  String get visibilityModerate;

  /// No description provided for @visibilityModerateImperial.
  ///
  /// In de, this message translates to:
  /// **'mittel (15–30 ft)'**
  String get visibilityModerateImperial;

  /// No description provided for @visibilityGood.
  ///
  /// In de, this message translates to:
  /// **'gut (10–20 m)'**
  String get visibilityGood;

  /// No description provided for @visibilityGoodImperial.
  ///
  /// In de, this message translates to:
  /// **'gut (30–65 ft)'**
  String get visibilityGoodImperial;

  /// No description provided for @visibilityExcellent.
  ///
  /// In de, this message translates to:
  /// **'sehr gut (> 20 m)'**
  String get visibilityExcellent;

  /// No description provided for @visibilityExcellentImperial.
  ///
  /// In de, this message translates to:
  /// **'sehr gut (> 65 ft)'**
  String get visibilityExcellentImperial;

  /// No description provided for @visibilityShortPoor.
  ///
  /// In de, this message translates to:
  /// **'Sicht schlecht'**
  String get visibilityShortPoor;

  /// No description provided for @visibilityShortModerate.
  ///
  /// In de, this message translates to:
  /// **'Sicht mittel'**
  String get visibilityShortModerate;

  /// No description provided for @visibilityShortGood.
  ///
  /// In de, this message translates to:
  /// **'Sicht gut'**
  String get visibilityShortGood;

  /// No description provided for @visibilityShortExcellent.
  ///
  /// In de, this message translates to:
  /// **'Sicht sehr gut'**
  String get visibilityShortExcellent;

  /// No description provided for @fieldCurrent.
  ///
  /// In de, this message translates to:
  /// **'Strömung'**
  String get fieldCurrent;

  /// No description provided for @currentNone.
  ///
  /// In de, this message translates to:
  /// **'keine'**
  String get currentNone;

  /// No description provided for @currentLight.
  ///
  /// In de, this message translates to:
  /// **'leicht'**
  String get currentLight;

  /// No description provided for @currentModerate.
  ///
  /// In de, this message translates to:
  /// **'mittel'**
  String get currentModerate;

  /// No description provided for @currentStrong.
  ///
  /// In de, this message translates to:
  /// **'stark'**
  String get currentStrong;

  /// No description provided for @currentShortNone.
  ///
  /// In de, this message translates to:
  /// **'keine Strömung'**
  String get currentShortNone;

  /// No description provided for @currentShortLight.
  ///
  /// In de, this message translates to:
  /// **'Strömung leicht'**
  String get currentShortLight;

  /// No description provided for @currentShortModerate.
  ///
  /// In de, this message translates to:
  /// **'Strömung mittel'**
  String get currentShortModerate;

  /// No description provided for @currentShortStrong.
  ///
  /// In de, this message translates to:
  /// **'Strömung stark'**
  String get currentShortStrong;

  /// No description provided for @fieldDiveKinds.
  ///
  /// In de, this message translates to:
  /// **'Tauchgangsart'**
  String get fieldDiveKinds;

  /// No description provided for @diveKindReef.
  ///
  /// In de, this message translates to:
  /// **'Riff'**
  String get diveKindReef;

  /// No description provided for @diveKindWreck.
  ///
  /// In de, this message translates to:
  /// **'Wrack'**
  String get diveKindWreck;

  /// No description provided for @diveKindWall.
  ///
  /// In de, this message translates to:
  /// **'Steilwand'**
  String get diveKindWall;

  /// No description provided for @diveKindCave.
  ///
  /// In de, this message translates to:
  /// **'Höhle'**
  String get diveKindCave;

  /// No description provided for @diveKindNight.
  ///
  /// In de, this message translates to:
  /// **'Nacht'**
  String get diveKindNight;

  /// No description provided for @diveKindLake.
  ///
  /// In de, this message translates to:
  /// **'See'**
  String get diveKindLake;

  /// No description provided for @diveKindTraining.
  ///
  /// In de, this message translates to:
  /// **'Ausbildung'**
  String get diveKindTraining;

  /// No description provided for @diveKindDrift.
  ///
  /// In de, this message translates to:
  /// **'Drift'**
  String get diveKindDrift;

  /// No description provided for @detailConditions.
  ///
  /// In de, this message translates to:
  /// **'BEDINGUNGEN'**
  String get detailConditions;

  /// No description provided for @conditionsLastAt.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt bei {site}: {conditions}'**
  String conditionsLastAt(String site, String conditions);

  /// No description provided for @visibilityDetail.
  ///
  /// In de, this message translates to:
  /// **'Sicht {level}'**
  String visibilityDetail(String level);

  /// No description provided for @statsLoadError.
  ///
  /// In de, this message translates to:
  /// **'Die Statistik konnte nicht geladen werden.'**
  String get statsLoadError;

  /// No description provided for @shareDiveTooltip.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang teilen'**
  String get shareDiveTooltip;

  /// No description provided for @shareTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang teilen'**
  String get shareTitle;

  /// No description provided for @shareAction.
  ///
  /// In de, this message translates to:
  /// **'Teilen'**
  String get shareAction;

  /// No description provided for @sharePickPhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto wählen'**
  String get sharePickPhoto;

  /// No description provided for @shareRemovePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto entfernen'**
  String get shareRemovePhoto;

  /// No description provided for @shareSize.
  ///
  /// In de, this message translates to:
  /// **'Größe'**
  String get shareSize;

  /// No description provided for @shareOpacity.
  ///
  /// In de, this message translates to:
  /// **'Deckkraft'**
  String get shareOpacity;

  /// No description provided for @sharePosition.
  ///
  /// In de, this message translates to:
  /// **'Position'**
  String get sharePosition;

  /// No description provided for @sharePositionTop.
  ///
  /// In de, this message translates to:
  /// **'Oben'**
  String get sharePositionTop;

  /// No description provided for @sharePositionMiddle.
  ///
  /// In de, this message translates to:
  /// **'Mitte'**
  String get sharePositionMiddle;

  /// No description provided for @sharePositionBottom.
  ///
  /// In de, this message translates to:
  /// **'Unten'**
  String get sharePositionBottom;

  /// No description provided for @shareSizeValue.
  ///
  /// In de, this message translates to:
  /// **'Größe {percent} Prozent'**
  String shareSizeValue(int percent);

  /// No description provided for @shareOpacityValue.
  ///
  /// In de, this message translates to:
  /// **'Deckkraft {percent} Prozent'**
  String shareOpacityValue(int percent);

  /// No description provided for @sharePreviewPhoto.
  ///
  /// In de, this message translates to:
  /// **'Vorschau: Tauchangaben auf Foto'**
  String get sharePreviewPhoto;

  /// No description provided for @sharePreviewPlain.
  ///
  /// In de, this message translates to:
  /// **'Vorschau: Tauchangaben auf farbiger Fläche'**
  String get sharePreviewPlain;

  /// No description provided for @shareCardSemantics.
  ///
  /// In de, this message translates to:
  /// **'Tauchangaben, Position {position}, Größe {percent} %'**
  String shareCardSemantics(String position, int percent);

  /// No description provided for @sharePhotoFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Foto konnte nicht geöffnet werden.'**
  String get sharePhotoFailed;

  /// No description provided for @shareFailed.
  ///
  /// In de, this message translates to:
  /// **'Teilen hat nicht geklappt. Versuch es noch einmal.'**
  String get shareFailed;

  /// No description provided for @shareCardFallbackTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang #{number}'**
  String shareCardFallbackTitle(int number);

  /// No description provided for @shareCardFallbackTitleNoNumber.
  ///
  /// In de, this message translates to:
  /// **'Tauchgang'**
  String get shareCardFallbackTitleNoNumber;

  /// No description provided for @shareCardMax.
  ///
  /// In de, this message translates to:
  /// **'max.'**
  String get shareCardMax;

  /// No description provided for @shareCardDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get shareCardDuration;

  /// No description provided for @shareCardWater.
  ///
  /// In de, this message translates to:
  /// **'Wasser'**
  String get shareCardWater;

  /// No description provided for @shareCardBrand.
  ///
  /// In de, this message translates to:
  /// **'DiveDown'**
  String get shareCardBrand;

  /// No description provided for @settingsLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// Language setting: follow the phone's language
  ///
  /// In de, this message translates to:
  /// **'Wie Gerät'**
  String get settingsLanguageSystem;

  /// No description provided for @units.
  ///
  /// In de, this message translates to:
  /// **'Einheiten'**
  String get units;

  /// No description provided for @unitsMetric.
  ///
  /// In de, this message translates to:
  /// **'Metrisch'**
  String get unitsMetric;

  /// No description provided for @unitsImperial.
  ///
  /// In de, this message translates to:
  /// **'Imperial'**
  String get unitsImperial;

  /// No description provided for @unitsMetricHint.
  ///
  /// In de, this message translates to:
  /// **'m, bar, °C, kg'**
  String get unitsMetricHint;

  /// No description provided for @unitsImperialHint.
  ///
  /// In de, this message translates to:
  /// **'ft, psi, °F, lb'**
  String get unitsImperialHint;

  /// Date pattern of package:intl (DateFormat), e.g. 14.11.2026
  ///
  /// In de, this message translates to:
  /// **'dd.MM.yyyy'**
  String get formatDate;

  /// Date pattern without year, e.g. 14.11.
  ///
  /// In de, this message translates to:
  /// **'dd.MM.'**
  String get formatShortDate;

  /// Date pattern read aloud by screen readers, e.g. 14. November
  ///
  /// In de, this message translates to:
  /// **'d. MMMM'**
  String get formatSpokenDate;

  /// Decimal separator for numbers: comma or point
  ///
  /// In de, this message translates to:
  /// **','**
  String get decimalSeparator;

  /// Breathing gas with 21 % oxygen
  ///
  /// In de, this message translates to:
  /// **'Luft'**
  String get gasAir;

  /// No description provided for @feedbackSubjectBug.
  ///
  /// In de, this message translates to:
  /// **'DiveDown: Fehler'**
  String get feedbackSubjectBug;

  /// No description provided for @feedbackSubjectIdea.
  ///
  /// In de, this message translates to:
  /// **'DiveDown: Verbesserungsvorschlag'**
  String get feedbackSubjectIdea;

  /// Start of the backup file name, no spaces or accents
  ///
  /// In de, this message translates to:
  /// **'DiveDown-Sicherung'**
  String get backupFilePrefix;

  /// Start of the diagnostics file name, no spaces or accents
  ///
  /// In de, this message translates to:
  /// **'DiveDown-Diagnose'**
  String get diagnosticsFilePrefix;

  /// No description provided for @fieldPartners.
  ///
  /// In de, this message translates to:
  /// **'Tauchpartner'**
  String get fieldPartners;

  /// No description provided for @partnerAddField.
  ///
  /// In de, this message translates to:
  /// **'Name hinzufügen'**
  String get partnerAddField;

  /// No description provided for @partnerCreateAs.
  ///
  /// In de, this message translates to:
  /// **'‚{name}‘ als {role} anlegen'**
  String partnerCreateAs(String name, String role);

  /// No description provided for @partnerRemove.
  ///
  /// In de, this message translates to:
  /// **'{name}, {role}, entfernen'**
  String partnerRemove(String name, String role);

  /// No description provided for @partnerRoleBuddy.
  ///
  /// In de, this message translates to:
  /// **'Buddy'**
  String get partnerRoleBuddy;

  /// No description provided for @partnerRoleGuide.
  ///
  /// In de, this message translates to:
  /// **'Guide'**
  String get partnerRoleGuide;

  /// No description provided for @sectionPartners.
  ///
  /// In de, this message translates to:
  /// **'TAUCHPARTNER'**
  String get sectionPartners;

  /// No description provided for @partnersEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tauchpartner. Du legst sie beim Tauchgang an.'**
  String get partnersEmpty;

  /// No description provided for @partnerEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchpartner bearbeiten'**
  String get partnerEditTitle;

  /// No description provided for @partnerNameField.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get partnerNameField;

  /// No description provided for @partnerNameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte einen Namen eingeben.'**
  String get partnerNameMissing;

  /// No description provided for @partnerNameTaken.
  ///
  /// In de, this message translates to:
  /// **'Diesen Tauchpartner gibt es schon.'**
  String get partnerNameTaken;

  /// No description provided for @partnerDeleteQuestion.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen? Bei bisherigen Tauchgängen bleibt der Name stehen.'**
  String partnerDeleteQuestion(String name);

  /// No description provided for @partnerWithRole.
  ///
  /// In de, this message translates to:
  /// **'{name} · {role}'**
  String partnerWithRole(String name, String role);

  /// No description provided for @sectionCertifications.
  ///
  /// In de, this message translates to:
  /// **'TAUCHSCHEINE'**
  String get sectionCertifications;

  /// No description provided for @certificationsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tauchscheine eingetragen.'**
  String get certificationsEmpty;

  /// No description provided for @certificationAdd.
  ///
  /// In de, this message translates to:
  /// **'Tauchschein hinzufügen'**
  String get certificationAdd;

  /// No description provided for @certificationNewTitle.
  ///
  /// In de, this message translates to:
  /// **'Neuer Tauchschein'**
  String get certificationNewTitle;

  /// No description provided for @certificationEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Tauchschein bearbeiten'**
  String get certificationEditTitle;

  /// No description provided for @certificationOrgField.
  ///
  /// In de, this message translates to:
  /// **'Organisation (z. B. PADI, SSI, CMAS)'**
  String get certificationOrgField;

  /// No description provided for @certificationNameField.
  ///
  /// In de, this message translates to:
  /// **'Stufe / Bezeichnung (z. B. AOWD)'**
  String get certificationNameField;

  /// No description provided for @certificationNumberField.
  ///
  /// In de, this message translates to:
  /// **'Nummer (optional)'**
  String get certificationNumberField;

  /// No description provided for @certificationDateField.
  ///
  /// In de, this message translates to:
  /// **'Ausgestellt am (optional)'**
  String get certificationDateField;

  /// No description provided for @certificationDatePick.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get certificationDatePick;

  /// No description provided for @certificationDateClear.
  ///
  /// In de, this message translates to:
  /// **'Datum entfernen'**
  String get certificationDateClear;

  /// No description provided for @certificationNotesField.
  ///
  /// In de, this message translates to:
  /// **'Notiz (optional)'**
  String get certificationNotesField;

  /// No description provided for @certificationOrgMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Organisation eingeben.'**
  String get certificationOrgMissing;

  /// No description provided for @certificationNameMissing.
  ///
  /// In de, this message translates to:
  /// **'Bitte eine Stufe oder Bezeichnung eingeben.'**
  String get certificationNameMissing;

  /// No description provided for @certificationDeleteQuestion.
  ///
  /// In de, this message translates to:
  /// **'Tauchschein ‚{name}‘ löschen?'**
  String certificationDeleteQuestion(String name);

  /// No description provided for @certificationCardField.
  ///
  /// In de, this message translates to:
  /// **'Kartenbild (optional)'**
  String get certificationCardField;

  /// No description provided for @certificationCardHint.
  ///
  /// In de, this message translates to:
  /// **'Speichere ein Foto oder eine geteilte Karte (z. B. aus der PADI-App) offline. Ort und Kameradaten werden nicht übernommen.'**
  String get certificationCardHint;

  /// No description provided for @certificationCardPick.
  ///
  /// In de, this message translates to:
  /// **'Kartenbild wählen'**
  String get certificationCardPick;

  /// No description provided for @certificationCardChange.
  ///
  /// In de, this message translates to:
  /// **'Bild ändern'**
  String get certificationCardChange;

  /// No description provided for @certificationCardRemove.
  ///
  /// In de, this message translates to:
  /// **'Bild entfernen'**
  String get certificationCardRemove;

  /// No description provided for @certificationCardShow.
  ///
  /// In de, this message translates to:
  /// **'Karte im Vollbild zeigen'**
  String get certificationCardShow;

  /// No description provided for @certificationCardTooLarge.
  ///
  /// In de, this message translates to:
  /// **'Das Bild ist zu groß.'**
  String get certificationCardTooLarge;

  /// No description provided for @certificationCardUnreadable.
  ///
  /// In de, this message translates to:
  /// **'Dieses Bild konnte nicht gelesen werden.'**
  String get certificationCardUnreadable;

  /// No description provided for @certificationCardZoomHint.
  ///
  /// In de, this message translates to:
  /// **'Mit zwei Fingern zoomen'**
  String get certificationCardZoomHint;

  /// No description provided for @detailSurfaceInterval.
  ///
  /// In de, this message translates to:
  /// **'Oberflächenpause'**
  String get detailSurfaceInterval;

  /// No description provided for @detailPreviousDive.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Tauchgang'**
  String get detailPreviousDive;

  /// No description provided for @detailNextDive.
  ///
  /// In de, this message translates to:
  /// **'Nächster Tauchgang'**
  String get detailNextDive;

  /// No description provided for @detailOpenMap.
  ///
  /// In de, this message translates to:
  /// **'Auf Karte öffnen'**
  String get detailOpenMap;

  /// No description provided for @statsWorldMap.
  ///
  /// In de, this message translates to:
  /// **'TAUCHORTE'**
  String get statsWorldMap;

  /// No description provided for @statsMapCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Ort auf der Karte} other{{count} Orte auf der Karte}}'**
  String statsMapCount(int count);

  /// No description provided for @logbookSearchAction.
  ///
  /// In de, this message translates to:
  /// **'Tauchgänge suchen'**
  String get logbookSearchAction;

  /// No description provided for @logbookSearchHint.
  ///
  /// In de, this message translates to:
  /// **'Tauchplatz, Notiz, Partner …'**
  String get logbookSearchHint;

  /// No description provided for @logbookSearchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche zurücksetzen'**
  String get logbookSearchClear;

  /// No description provided for @logbookFilterAllYears.
  ///
  /// In de, this message translates to:
  /// **'Alle Jahre'**
  String get logbookFilterAllYears;

  /// No description provided for @logbookFilterRatingHigh.
  ///
  /// In de, this message translates to:
  /// **'Ab 4 ★'**
  String get logbookFilterRatingHigh;

  /// No description provided for @logbookFilterEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Tauchgänge passen zur Suche.'**
  String get logbookFilterEmpty;

  /// No description provided for @logbookFilterReset.
  ///
  /// In de, this message translates to:
  /// **'Filter zurücksetzen'**
  String get logbookFilterReset;

  /// No description provided for @logbookFilterCount.
  ///
  /// In de, this message translates to:
  /// **'{shown} von {total}'**
  String logbookFilterCount(int shown, int total);

  /// No description provided for @exportEntry.
  ///
  /// In de, this message translates to:
  /// **'Logbuch exportieren'**
  String get exportEntry;

  /// No description provided for @exportSheetTitle.
  ///
  /// In de, this message translates to:
  /// **'Logbuch exportieren'**
  String get exportSheetTitle;

  /// No description provided for @exportCsvTitle.
  ///
  /// In de, this message translates to:
  /// **'CSV-Tabelle'**
  String get exportCsvTitle;

  /// No description provided for @exportCsvSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Für Excel, Numbers und eigene Auswertungen'**
  String get exportCsvSubtitle;

  /// No description provided for @exportUddfTitle.
  ///
  /// In de, this message translates to:
  /// **'UDDF-Tauchdatei'**
  String get exportUddfTitle;

  /// No description provided for @exportUddfSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Offener Standard inkl. Tiefenprofilen für andere Tauch-Apps'**
  String get exportUddfSubtitle;

  /// No description provided for @exportEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Tauchgänge zum Exportieren.'**
  String get exportEmpty;

  /// No description provided for @exportFailed.
  ///
  /// In de, this message translates to:
  /// **'Export hat nicht geklappt. Versuch es noch einmal.'**
  String get exportFailed;

  /// No description provided for @exportFilePrefix.
  ///
  /// In de, this message translates to:
  /// **'DiveDown-Export'**
  String get exportFilePrefix;

  /// No description provided for @previewSetPartners.
  ///
  /// In de, this message translates to:
  /// **'Tauchpartner für Ausgewählte'**
  String get previewSetPartners;

  /// No description provided for @previewSetEquipment.
  ///
  /// In de, this message translates to:
  /// **'Ausrüstung für Ausgewählte'**
  String get previewSetEquipment;

  /// No description provided for @previewPartnersTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Tauchpartner für 1 Tauchgang} other{Tauchpartner für {count} Tauchgänge}}'**
  String previewPartnersTitle(int count);

  /// No description provided for @previewEquipmentTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Ausrüstung für 1 Tauchgang} other{Ausrüstung für {count} Tauchgänge}}'**
  String previewEquipmentTitle(int count);

  /// No description provided for @previewUseDefaultEquipment.
  ///
  /// In de, this message translates to:
  /// **'Standard-Ausrüstung wählen'**
  String get previewUseDefaultEquipment;

  /// No description provided for @previewApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get previewApply;

  /// No description provided for @previewClearSelection.
  ///
  /// In de, this message translates to:
  /// **'Auswahl leeren'**
  String get previewClearSelection;

  /// No description provided for @previewEquipmentCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Ausrüstungsteil} other{{count} Ausrüstungsteile}}'**
  String previewEquipmentCount(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['de', 'en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
