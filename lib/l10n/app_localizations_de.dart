// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'DiveDown';

  @override
  String get navLogbook => 'Logbuch';

  @override
  String get navImport => 'Importieren';

  @override
  String get navProfile => 'Profil';

  @override
  String get navSettings => 'Einstellungen';

  @override
  String get retry => 'Erneut versuchen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get delete => 'Löschen';

  @override
  String get undo => 'Rückgängig';

  @override
  String get save => 'Speichern';

  @override
  String get valueMissing => '—';

  @override
  String get startupError => 'Das Logbuch konnte nicht geöffnet werden.';

  @override
  String get settingsLicences => 'Open-Source-Lizenzen';

  @override
  String get settingsSectionDiver => 'TAUCHER';

  @override
  String get settingsSectionDevices => 'GERÄTE';

  @override
  String get settingsSectionAppearance => 'DARSTELLUNG';

  @override
  String get settingsSectionAbout => 'ÜBER DIVEDOWN';

  @override
  String get settingsSectionData => 'DATEN';

  @override
  String get settingsSectionHelp => 'HILFE';

  @override
  String get diagnosticsTitle => 'Diagnose-Logs teilen';

  @override
  String get diagnosticsInfo =>
      'Hilf bei der Fehlersuche: Schicke das Protokoll an den Entwickler. Es enthält keine Orte, Namen oder Gesundheitswerte.';

  @override
  String get diagnosticsEmpty => 'Noch keine Einträge im Protokoll.';

  @override
  String diagnosticsMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '… $countString weitere Zeilen',
      one: '… 1 weitere Zeile',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsShare => 'Teilen';

  @override
  String get diagnosticsHint => 'Am besten per Mail.';

  @override
  String get diagnosticsFailed => 'Das Protokoll konnte nicht geteilt werden.';

  @override
  String get sendLogs => 'Logs an Entwickler senden';

  @override
  String get backupEntry => 'Logbuch sichern';

  @override
  String get restoreEntry => 'Logbuch wiederherstellen';

  @override
  String get backupInfo =>
      'Erstellt eine Datei mit allen Tauchgängen. Speichere sie z. B. in „Dateien“ oder schicke sie dir per Mail.';

  @override
  String get backupWarning =>
      'Die Datei ist nicht verschlüsselt und enthält Gesundheitsdaten (Puls).';

  @override
  String get backupCreate => 'Sicherung erstellen';

  @override
  String get backupCreated => 'Sicherung erstellt';

  @override
  String get backupFailed => 'Die Sicherung konnte nicht erstellt werden.';

  @override
  String restoreSummary(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Sicherung vom $date · $count Tauchgänge',
      one: 'Sicherung vom $date · 1 Tauchgang',
    );
    return '$_temp0';
  }

  @override
  String get restoreReplaceInfo =>
      'Dein aktuelles Logbuch wird ersetzt. Vorher wird automatisch eine Kopie angelegt.';

  @override
  String get restoreAction => 'Wiederherstellen';

  @override
  String get restoreRunning => 'Logbuch wird wiederhergestellt …';

  @override
  String get restoreDone => 'Wiederhergestellt';

  @override
  String get restoreInvalid =>
      'Diese Datei ist keine gültige DiveDown-Sicherung.';

  @override
  String get restoreCorrupt =>
      'Die Sicherung ist beschädigt und kann nicht verwendet werden.';

  @override
  String get restoreNewer =>
      'Diese Sicherung stammt aus einer neueren DiveDown-Version. Bitte aktualisiere die App zuerst.';

  @override
  String get restoreTooLarge =>
      'Die Datei ist zu groß für eine DiveDown-Sicherung.';

  @override
  String get restoreFailed =>
      'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch ist unverändert.';

  @override
  String get restoreFailedDamaged =>
      'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch konnte nicht zurückgeholt werden. Eine Kopie liegt noch auf diesem Gerät. Lösche die App nicht und melde dich beim Entwickler.';

  @override
  String get restoreFailedNoCopy =>
      'Wiederherstellen fehlgeschlagen. Dein bisheriges Logbuch kann nicht gelesen werden. Lösche die App nicht und melde dich beim Entwickler.';

  @override
  String get saveFailed =>
      'Speichern fehlgeschlagen. Deine Eingaben sind noch da. Versuch es erneut.';

  @override
  String get changeFailed => 'Änderung nicht gespeichert. Versuch es erneut.';

  @override
  String get undoFailed =>
      'Der Tauchgang ist noch gelöscht. Versuch es erneut.';

  @override
  String get deleteFailed =>
      'Löschen fehlgeschlagen. Der Tauchgang ist noch da. Versuch es erneut.';

  @override
  String get storageFull =>
      'Nicht genug Speicherplatz. Gib Speicher frei und versuch es erneut.';

  @override
  String get reminderNever => 'Noch keine Sicherung.';

  @override
  String reminderLast(int days) {
    return 'Letzte Sicherung vor $days Tagen.';
  }

  @override
  String get reminderAction => 'Jetzt sichern';

  @override
  String get reminderDismiss => 'Erinnerung ausblenden';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsRenameTitle => 'Name ändern';

  @override
  String get settingsStartNumber => 'Nummerierung beginnt bei';

  @override
  String get settingsStartNumberHint =>
      'Für Tauchgänge aus früheren Logbüchern';

  @override
  String get settingsStartNumberInvalid =>
      'Bitte eine Zahl von 1 bis 9999 eingeben.';

  @override
  String get settingsShiftTitle => 'Nummern verschieben?';

  @override
  String settingsShiftBody(int from, int to, int newFrom, int newTo) {
    return 'Aus #$from–#$to werden #$newFrom–#$newTo.';
  }

  @override
  String get settingsShift => 'Verschieben';

  @override
  String get settingsNoDevices => 'Noch kein Tauchcomputer verbunden.';

  @override
  String get settingsConnectDevice => 'Tauchcomputer verbinden';

  @override
  String settingsLastDive(String date) {
    return 'Zuletzt: $date';
  }

  @override
  String get settingsNoDivesYet => 'Noch keine Tauchgänge';

  @override
  String settingsForgetTooltip(String name) {
    return '$name vergessen';
  }

  @override
  String settingsForgetTitle(String name) {
    return '$name vergessen?';
  }

  @override
  String get settingsForgetBody =>
      'Beim nächsten Übertragen werden alle Tauchgänge erneut gelesen; Duplikate werden erkannt.';

  @override
  String get settingsForget => 'Vergessen';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Hell';

  @override
  String get settingsThemeDark => 'Dunkel';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String settingsLibdc(String version) {
    return 'libdivecomputer $version';
  }

  @override
  String get settingsLicence => 'Lizenz: GPL-3.0-or-later';

  @override
  String get settingsPrivacy => 'Datenschutzerklärung';

  @override
  String get settingsSource => 'Quellcode';

  @override
  String siteUseNew(String name) {
    return '‚$name‘ als neuen Tauchplatz verwenden';
  }

  @override
  String get welcomeTitle => 'Willkommen bei DiveDown';

  @override
  String get welcomeBody =>
      'Wer taucht? Den Namen kannst du später in den Einstellungen ändern.';

  @override
  String get welcomeName => 'Name';

  @override
  String get welcomeNameMissing => 'Bitte gib einen Namen ein.';

  @override
  String get welcomeStart => 'Los geht’s';

  @override
  String get welcomeLocalOnly => 'Alle Daten bleiben auf diesem Gerät.';

  @override
  String get tourEntry => 'Rundgang ansehen';

  @override
  String get tourBack => 'Zurück';

  @override
  String get tourNext => 'Weiter';

  @override
  String get tourDone => 'Fertig';

  @override
  String get tourSkip => 'Überspringen';

  @override
  String get tourClose => 'Schließen';

  @override
  String tourPage(int page, int count) {
    return '$page von $count';
  }

  @override
  String tourPageSpoken(int page, int count) {
    return 'Seite $page von $count';
  }

  @override
  String get tourAddTitle => 'Tauchgänge eintragen';

  @override
  String get tourAddManual => 'Von Hand';

  @override
  String get tourAddManualText =>
      'Tippe im Logbuch oben rechts auf das Plus und dann auf ‚Manuell eintragen‘.';

  @override
  String get tourAddComputer => 'Tauchcomputer';

  @override
  String get tourAddComputerText =>
      'Tippe im Logbuch oben rechts auf das Plus und übertrage deine Tauchgänge per Bluetooth.';

  @override
  String get tourAddFit => 'FIT-Datei';

  @override
  String get tourAddFitText =>
      'Importiere Dateien aus der Suunto-App oder von Garmin.';

  @override
  String get tourAddHealth => 'Apple Health';

  @override
  String get tourAddHealthText =>
      'Importiere Tauchgänge deiner Apple Watch. Benötigt iOS 17 oder neuer.';

  @override
  String get tourLogbookTitle => 'Logbuch und Statistik';

  @override
  String get tourLogbookList => 'Logbuch';

  @override
  String get tourLogbookListText =>
      'Hier stehen alle deine Tauchgänge, der neueste oben. Tippe auf einen Tauchgang, um alle Angaben zu sehen und vor oder zurück zu blättern.';

  @override
  String get tourLogbookSearch => 'Suche und Filter';

  @override
  String get tourLogbookSearchText =>
      'Suche nach Tauchplatz, Notizen oder Tauchpartner und filtere nach Jahr, Tauchgangsart oder Bewertung.';

  @override
  String get tourLogbookStats => 'Statistik und Weltkarte';

  @override
  String get tourLogbookStatsText =>
      'Unter ‚Statistik‘ siehst du deine Offline-Weltkarte, Rekorde, Jahre und Tauchplätze.';

  @override
  String get tourProfileTitle => 'Dein Tauchprofil';

  @override
  String get tourProfileIntro =>
      'Bei Tauchgängen mit aufgezeichneten Messwerten kannst du mehr sehen:';

  @override
  String get tourProfileValues => 'Werte';

  @override
  String get tourProfileValuesText =>
      'Tippe auf die Kurve, um Tiefe und andere Werte zu diesem Zeitpunkt zu sehen.';

  @override
  String get tourProfileLayers => 'Ebenen';

  @override
  String get tourProfileLayersText =>
      'Blende Temperatur, Flaschendruck, Luftverbrauch oder Puls ein, wenn es diese Werte gibt.';

  @override
  String get tourProfileFullscreen => 'Vollbild';

  @override
  String get tourProfileFullscreenText =>
      'Tippe auf ‚Vollbild‘. Mit zwei Fingern vergrößerst du die Kurve.';

  @override
  String get tourProfileNote => 'Alle Werte sind nur zur Anzeige.';

  @override
  String get tourShareTitle => 'Tauchgang teilen';

  @override
  String get tourShareImage => 'Bild erstellen';

  @override
  String get tourShareImageText =>
      'Öffne einen Tauchgang und tippe oben auf das Teilen-Symbol.';

  @override
  String get tourSharePhoto => 'Eigenes Foto';

  @override
  String get tourSharePhotoText =>
      'Wähle ein Foto als Hintergrund und schiebe die Karte mit den Tauchangaben an die richtige Stelle.';

  @override
  String get tourShareSend => 'Teilen';

  @override
  String get tourShareSendText =>
      'Du entscheidest, mit welcher App du das Bild verschickst.';

  @override
  String get tourGearTitle => 'Profil, Ausrüstung und Scheine';

  @override
  String get tourGearAdd => 'Ausrüstung';

  @override
  String get tourGearAddText => 'Trage deine Ausrüstung unter ‚Profil‘ ein.';

  @override
  String get tourGearDefault => 'Standard';

  @override
  String get tourGearDefaultText =>
      'Teile mit ‚Standard‘ kommen automatisch in neue Tauchgänge.';

  @override
  String get tourGearWeight => 'Blei';

  @override
  String get tourGearWeightText =>
      'Trage dein Blei beim Tauchgang ein. Beim nächsten Mal am selben Platz siehst du, wie viel es war.';

  @override
  String get tourGearPartners => 'Tauchpartner';

  @override
  String get tourGearPartnersText =>
      'Trage beim Tauchgang ein, wer dabei war. Neue Personen legst du dort als Buddy oder Guide an.';

  @override
  String get tourGearCerts => 'Tauchscheine';

  @override
  String get tourGearCertsText =>
      'Speichere deine Brevets samt Kartenbild (z. B. aus der PADI-App) und Nummer offline unter ‚Profil‘ bei TAUCHSCHEINE.';

  @override
  String get tourSafeTitle => 'Sichern, Export und Hilfe';

  @override
  String get tourSafeBackup => 'Sichern';

  @override
  String get tourSafeBackupText =>
      'Deine Daten liegen nur auf diesem Gerät. Tippe in den Einstellungen (Zahnrad unter ‚Profil‘) regelmäßig auf ‚Logbuch sichern‘.';

  @override
  String get tourSafeRestore => 'Wiederherstellen';

  @override
  String get tourSafeRestoreText =>
      'Mit ‚Logbuch wiederherstellen‘ holst du eine Sicherung zurück, auch auf einem neuen Handy.';

  @override
  String get tourSafeExport => 'Exportieren';

  @override
  String get tourSafeExportText =>
      'Mit ‚Logbuch exportieren‘ teilst du dein Logbuch als CSV-Tabelle oder im offenen UDDF-Format inkl. Tiefenprofilen.';

  @override
  String get tourSafeHelp => 'Hilfe';

  @override
  String get tourSafeHelpText =>
      'In den Einstellungen unter HILFE kannst du einen Fehler melden, eine Verbesserung vorschlagen oder diesen Rundgang noch einmal ansehen.';

  @override
  String get logbookEmptyTitle => 'Noch keine Tauchgänge';

  @override
  String get logbookEmptyBody =>
      'Importiere vom Tauchcomputer oder trage einen Tauchgang von Hand ein.';

  @override
  String get logbookManualEntry => 'Manuell eintragen';

  @override
  String get addDive => 'Tauchgang hinzufügen';

  @override
  String get logbookLoadError => 'Das Logbuch konnte nicht geladen werden.';

  @override
  String get noSite => 'Ohne Tauchplatz';

  @override
  String logbookTileDives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tauchgänge',
      one: 'Tauchgang',
    );
    return '$_temp0';
  }

  @override
  String get logbookTileUnderwater => 'unter Wasser';

  @override
  String diveNumber(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return '#$numberString';
  }

  @override
  String diveNumberSpoken(int number) {
    final intl.NumberFormat numberNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String numberString = numberNumberFormat.format(number);

    return 'Tauchgang $numberString';
  }

  @override
  String depthSpoken(String depth) {
    return '$depth Meter';
  }

  @override
  String feetSpoken(int feet) {
    String _temp0 = intl.Intl.pluralLogic(
      feet,
      locale: localeName,
      other: '$feet Fuß',
      one: '1 Fuß',
    );
    return '$_temp0';
  }

  @override
  String durationSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes Minuten',
      one: '1 Minute',
    );
    return '$_temp0';
  }

  @override
  String get sourceDiveComputer => 'Tauchcomputer';

  @override
  String get sourceFit => 'Datei';

  @override
  String get sourceAppleHealth => 'Apple Watch';

  @override
  String get sourceManual => 'Von Hand';

  @override
  String get sourceSpokenDiveComputer => 'vom Tauchcomputer';

  @override
  String get sourceSpokenFit => 'aus einer Datei';

  @override
  String get sourceSpokenAppleHealth => 'von der Apple Watch';

  @override
  String get sourceSpokenManual => 'von Hand eingetragen';

  @override
  String get diveDeleted => 'Tauchgang gelöscht.';

  @override
  String get detailEdit => 'Bearbeiten';

  @override
  String get detailAddSite => 'Tauchplatz hinzufügen';

  @override
  String get detailNotFound => 'Diesen Tauchgang gibt es nicht mehr.';

  @override
  String get detailLoadError => 'Der Tauchgang konnte nicht geladen werden.';

  @override
  String get diagnosticsReadError =>
      'Das Protokoll konnte nicht gelesen werden.';

  @override
  String get metricMaxDepth => 'Max. Tiefe';

  @override
  String get metricDuration => 'Dauer';

  @override
  String get metricAvgDepth => 'Ø-Tiefe';

  @override
  String get metricMinTemperature => 'Wassertemp. min';

  @override
  String get metricPressure => 'Druck';

  @override
  String get metricSac => 'Ø-SAC';

  @override
  String get metricGas => 'Gas';

  @override
  String get metricWaterType => 'Wassertyp';

  @override
  String get waterSalt => 'Salzwasser';

  @override
  String get waterFresh => 'Süßwasser';

  @override
  String get sacNeedsPressure =>
      'Für den Luftverbrauch werden Flaschendruck und Flaschengröße benötigt.';

  @override
  String get sacAddTankSize => 'Flaschengröße eintragen';

  @override
  String get estimatedProfile => 'Geschätztes Profil';

  @override
  String profileSemantics(String depth, String time, String duration) {
    return 'Tiefenprofil: max. $depth nach $time, Dauer $duration';
  }

  @override
  String get metricWater => 'Wasser';

  @override
  String get metricTank => 'Flasche';

  @override
  String get sacMeasured => 'gemessen';

  @override
  String sacEstimatedFrom(String pressure) {
    return 'geschätzt aus $pressure';
  }

  @override
  String get chipTemperature => 'Temperatur';

  @override
  String get chipAir => 'Flaschendruck';

  @override
  String get chipAirEstimated => 'Flaschendruck (geschätzt)';

  @override
  String get chipSac => 'Luftverbrauch';

  @override
  String get chipLayersSpoken => 'Ebenen im Diagramm';

  @override
  String profileAxesLimit(String name) {
    return 'Höchstens zwei Werte mit eigener Achse. „$name“ ist jetzt aus.';
  }

  @override
  String get valueTime => 'Zeit';

  @override
  String get valueDepth => 'Tiefe';

  @override
  String get valueTemperature => 'Temperatur';

  @override
  String get valueNdl => 'NDL';

  @override
  String get valueAmbient => 'Umgebung';

  @override
  String get valueAirNow => 'Luft jetzt';

  @override
  String get valueTankLeft => 'Noch in der Flasche';

  @override
  String get valueUsed => 'Bisher verbraucht';

  @override
  String valueAbout(String value) {
    return 'ca. $value';
  }

  @override
  String airEstimateNote(String pressure, String volume) {
    return 'Luftwerte geschätzt aus Start- und Enddruck ($pressure, $volume)';
  }

  @override
  String get airEnterPressure => 'Start- und Enddruck eintragen';

  @override
  String get profileDisclaimer => 'Werte vom Tauchcomputer, nur zur Anzeige.';

  @override
  String get profileDisclaimerEstimated =>
      'Werte vom Tauchcomputer, nur zur Anzeige. Luft ist geschätzt, weil kein Flaschendruck aufgezeichnet wurde.';

  @override
  String get profileShowTable => 'Als Tabelle anzeigen';

  @override
  String get profileFullscreen => 'Vollbild';

  @override
  String get profileFullscreenClose => 'Schließen';

  @override
  String profileRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get profileTableTitle => 'Minutenwerte';

  @override
  String get tanksTitle => 'Flaschen';

  @override
  String tankNumber(int number) {
    return 'Flasche $number';
  }

  @override
  String get eventsTitle => 'Ereignisse';

  @override
  String eventWarningSpoken(String event) {
    return 'Warnung: $event';
  }

  @override
  String get equipmentDeletedSuffix => '(gelöscht)';

  @override
  String get eventGasChange => 'Gaswechsel';

  @override
  String get eventAscent => 'Aufstieg zu schnell';

  @override
  String get eventSafetyStop => 'Sicherheitsstopp';

  @override
  String get eventDeco => 'Dekostopp';

  @override
  String get eventDeepStop => 'Tiefenstopp';

  @override
  String get eventCeiling => 'Deko-Grenze verletzt';

  @override
  String get eventViolation => 'Grenzwert überschritten';

  @override
  String get eventBookmark => 'Markierung';

  @override
  String get eventSurface => 'Aufgetaucht';

  @override
  String get eventRbt => 'Restgrundzeit';

  @override
  String get eventAirTime => 'Luftzeit';

  @override
  String get eventMaxDepth => 'Maximaltiefe';

  @override
  String get eventDiveTime => 'Tauchzeit';

  @override
  String get eventWorkload => 'Hohe Atemarbeit';

  @override
  String get eventTransmitter => 'Sender-Warnung';

  @override
  String get eventTissueLevel => 'Gewebesättigung';

  @override
  String get eventHeading => 'Kompass-Richtung';

  @override
  String get eventFloor => 'Tiefengrenze';

  @override
  String get eventOlf => 'Sauerstoffbelastung';

  @override
  String get eventPo2 => 'Sauerstoff-Partialdruck';

  @override
  String get eventRgbm => 'RGBM-Warnung';

  @override
  String eventUnknown(String code) {
    return 'Ereignis ($code)';
  }

  @override
  String get notesTitle => 'Notizen';

  @override
  String ratingSpoken(int stars) {
    return 'Bewertung: $stars von 5 Sternen';
  }

  @override
  String get deleteDialogTitle => 'Tauchgang löschen?';

  @override
  String get formNewTitle => 'Tauchgang eintragen';

  @override
  String get formEditTitle => 'Tauchgang bearbeiten';

  @override
  String get fieldSite => 'Tauchplatz';

  @override
  String get fieldDate => 'Datum';

  @override
  String get fieldStartTime => 'Startzeit';

  @override
  String get fieldDuration => 'Dauer (min)';

  @override
  String get fieldMaxDepth => 'Max. Tiefe (m)';

  @override
  String get fieldMaxDepthImperial => 'Max. Tiefe (ft)';

  @override
  String get fieldAvgDepth => 'Ø-Tiefe (m)';

  @override
  String get fieldAvgDepthImperial => 'Ø-Tiefe (ft)';

  @override
  String get fieldTemperature => 'Wassertemp. (°C)';

  @override
  String get fieldTemperatureImperial => 'Wassertemp. (°F)';

  @override
  String get fieldTankVolume => 'Flasche (l)';

  @override
  String get fieldTankVolumeImperial => 'Flasche (cuft)';

  @override
  String get fieldWorkingPressure => 'Arbeitsdruck (psi)';

  @override
  String get fieldStartPressure => 'Startdruck (bar)';

  @override
  String get fieldStartPressureImperial => 'Startdruck (psi)';

  @override
  String get fieldEndPressure => 'Enddruck (bar)';

  @override
  String get fieldEndPressureImperial => 'Enddruck (psi)';

  @override
  String get fieldO2 => 'O₂ (%)';

  @override
  String get fieldWaterType => 'Wassertyp';

  @override
  String get fieldNotes => 'Notizen';

  @override
  String get fieldRating => 'Bewertung';

  @override
  String ratingStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Sterne',
      one: '1 Stern',
    );
    return '$_temp0';
  }

  @override
  String requiredField(String label) {
    return '$label *';
  }

  @override
  String get discardTitle => 'Änderungen verwerfen?';

  @override
  String get discard => 'Verwerfen';

  @override
  String get keepEditing => 'Weiter bearbeiten';

  @override
  String get errorRequired => 'Bitte ausfüllen.';

  @override
  String get errorNotANumber => 'Bitte gib eine Zahl ein.';

  @override
  String get errorDateInFuture => 'Das Datum darf nicht in der Zukunft liegen.';

  @override
  String get errorDuration => 'Dauer muss zwischen 1 und 1.440 min liegen.';

  @override
  String get errorDepth => 'Tiefe muss zwischen 0 und 350 m liegen.';

  @override
  String get errorDepthImperial => 'Tiefe muss zwischen 0 und 1.148 ft liegen.';

  @override
  String get errorAvgDepthAboveMax =>
      'Die Ø-Tiefe darf nicht größer als die max. Tiefe sein.';

  @override
  String get errorTemperature =>
      'Temperatur muss zwischen −5 und 45 °C liegen.';

  @override
  String get errorTemperatureImperial =>
      'Temperatur muss zwischen 23 und 113 °F liegen.';

  @override
  String get errorVolume =>
      'Die Flaschengröße muss zwischen 0 und 30 l liegen.';

  @override
  String get errorVolumeImperial =>
      'Flaschengröße und Arbeitsdruck passen nicht zusammen.';

  @override
  String get errorVolumeNotPositive =>
      'Die Flaschengröße muss größer als 0 sein.';

  @override
  String get errorWorkingPressure =>
      'Arbeitsdruck muss zwischen 1 und 5.801 psi liegen.';

  @override
  String get errorPressure => 'Druck muss zwischen 0 und 400 bar liegen.';

  @override
  String get errorPressureImperial =>
      'Druck muss zwischen 0 und 5.801 psi liegen.';

  @override
  String get errorEndPressure =>
      'Der Enddruck muss kleiner als der Startdruck sein.';

  @override
  String get errorO2 => 'Der O₂-Anteil muss zwischen 1 und 100 % liegen.';

  @override
  String get errorWeight => 'Blei muss zwischen 0 und 40 kg liegen.';

  @override
  String get errorWeightImperial => 'Blei muss zwischen 0 und 88 lb liegen.';

  @override
  String get importSourceComputer => 'Tauchcomputer';

  @override
  String get importSourceComputerHint => 'Per Bluetooth übertragen';

  @override
  String get importSourceFit => 'FIT-Datei';

  @override
  String get importSourceFitHint => 'Datei aus der Suunto-App oder Garmin';

  @override
  String get importSourceHealth => 'Apple Health';

  @override
  String get importSourceHealthHint => 'Tauchgänge der Apple Watch';

  @override
  String get importComingSoon => 'Kommt mit einem der nächsten Updates.';

  @override
  String get btOff => 'Bluetooth ist ausgeschaltet.';

  @override
  String get btTurnOn => 'Bluetooth einschalten';

  @override
  String get btTurnOnIos => 'Schalte Bluetooth im Kontrollzentrum ein.';

  @override
  String get btExplain =>
      'DiveDown braucht Bluetooth, um Tauchgänge von deinem Tauchcomputer zu laden. Es werden keine anderen Geräte gespeichert.';

  @override
  String get btContinue => 'Weiter';

  @override
  String get btDenied =>
      'Ohne Bluetooth-Berechtigung kann DiveDown keine Tauchcomputer finden.';

  @override
  String get btOpenSettings => 'Einstellungen öffnen';

  @override
  String get scanPairHintEonCore =>
      'Aktiviere Bluetooth am Tauchcomputer: EON Core → Einstellungen → Verbindungen → Koppeln.';

  @override
  String get scanHintSuuntoWatch =>
      'Suunto Ocean und Nautic (experimentell): Schließe die Suunto-App ganz und bewege die Uhr kurz.';

  @override
  String get scanRunning => 'Suche nach Tauchcomputern …';

  @override
  String get scanStop => 'Stopp';

  @override
  String get scanAgain => 'Erneut suchen';

  @override
  String get scanNothing => 'Kein Tauchcomputer gefunden.';

  @override
  String get scanCheckBluetooth => 'Ist Bluetooth am Tauchcomputer aktiv?';

  @override
  String get scanCheckDistance => 'Liegt der Tauchcomputer nah am Handy?';

  @override
  String get scanCheckSuuntoApp =>
      'Schließe die Suunto-App ganz. Sie hält sonst die Verbindung zum EON Core, auch im Hintergrund.';

  @override
  String get scanCheckSuuntoWatch =>
      'Suunto Ocean oder Nautic: Ist die Uhr mit einem anderen Handy verbunden? Schalte dort Bluetooth aus.';

  @override
  String get scanKnown => 'Bekannt';

  @override
  String get scanExperimental =>
      'Experimentell: Prüfe die Tauchgänge nach der Übertragung.';

  @override
  String get scanUnsupported => 'Dieses Modell wird nicht direkt unterstützt.';

  @override
  String get scanUseFit => 'Nutze den Import per FIT-Datei.';

  @override
  String get scanFitGuide => 'Zur FIT-Anleitung';

  @override
  String get fitGuideTitle => 'So exportierst du aus der Suunto-App';

  @override
  String get fitGuideSteps =>
      '1. Öffne die Suunto-App und wähle den Tauchgang.\n2. Tippe auf ⋯ → ‚Exportieren‘ bzw. ‚Teilen‘ und wähle FIT.\n3. Wähle DiveDown oder speichere die Datei und öffne sie hier.';

  @override
  String get ok => 'OK';

  @override
  String transferConnecting(String name) {
    return 'Verbinde mit $name …';
  }

  @override
  String transferFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count neue Tauchgänge gefunden …',
      one: '1 neuer Tauchgang gefunden …',
    );
    return '$_temp0';
  }

  @override
  String get transferKeepClose =>
      'Halte den Tauchcomputer in der Nähe. Das kann einige Minuten dauern.';

  @override
  String get transferWatchDuration =>
      'Lass die Uhr neben dem Handy und DiveDown geöffnet. Bei vielen Tauchgängen kann es über 30 Minuten dauern.';

  @override
  String get transferWatchCode =>
      'Fragt das Handy nach einem Code, gib den Code ein, den die Uhr zeigt. Öffne währenddessen nicht die Suunto-App.';

  @override
  String get transferUpToDate =>
      'Alles auf dem neuesten Stand. Keine neuen Tauchgänge auf dem Tauchcomputer.';

  @override
  String get transferDone => 'Fertig';

  @override
  String get transferLost => 'Die Verbindung wurde unterbrochen.';

  @override
  String get transferPairingFailed =>
      'Die Kopplung mit dem Tauchcomputer hat nicht geklappt.';

  @override
  String get transferPairingHint =>
      'Verbinde noch einmal und gib den Code ein, den der Tauchcomputer zeigt. Klappt es wieder nicht, entferne ihn in den Bluetooth-Einstellungen des Handys und versuche es erneut. Eine Suunto-Uhr musst du danach vielleicht auch in der Suunto-App neu koppeln.';

  @override
  String transferPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tauchgänge wurden übertragen.',
      one: '1 Tauchgang wurde übertragen.',
    );
    return '$_temp0';
  }

  @override
  String get transferCheckReceived => 'Übertragene prüfen';

  @override
  String get transferReconnect => 'Erneut verbinden';

  @override
  String get transferCancelled => 'Übertragung abgebrochen.';

  @override
  String get transferFailed => 'Die Übertragung ist fehlgeschlagen.';

  @override
  String errorCode(String code) {
    return 'Fehlercode: $code';
  }

  @override
  String get pinTitle => 'Code eingeben';

  @override
  String pinBody(String name, String id) {
    return '$name (••$id) fragt nach einem Code. Gib den Code ein, der auf dem Tauchcomputer angezeigt wird.';
  }

  @override
  String get pinField => 'Code';

  @override
  String get pinConfirm => 'Bestätigen';

  @override
  String get pinTimeout => 'Zeit abgelaufen. Bitte erneut verbinden.';

  @override
  String get serialTitle => 'Andere Seriennummer';

  @override
  String serialBody(String product) {
    return 'Dieses Gerät meldet eine andere Seriennummer als dein gespeicherter ‚$product‘. Wenn du das Gerät nicht kennst, brich ab.';
  }

  @override
  String get serialUseAsNew => 'Als neues Gerät verwenden';

  @override
  String previewSourceComputer(String name) {
    return 'Vom Tauchcomputer: $name';
  }

  @override
  String previewSimilar(String date, String depth, String duration) {
    return 'Ähnlicher Tauchgang vorhanden ($date, $depth, $duration)';
  }

  @override
  String get previewSimilarInList => 'Ähnlicher Tauchgang in dieser Liste';

  @override
  String get previewSimilarPlain => 'Ähnlicher Tauchgang vorhanden';

  @override
  String get previewSameIdOtherData =>
      'Gleiche Kennung, aber abweichende Daten';

  @override
  String previewValuesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bei $count Tauchgängen wurden unplausible Messwerte entfernt.',
      one: 'Bei 1 Tauchgang wurden unplausible Messwerte entfernt.',
    );
    return '$_temp0';
  }

  @override
  String get previewAlreadyThere => 'Bereits im Logbuch';

  @override
  String get previewRejected =>
      'Unplausible Werte, kann nicht importiert werden.';

  @override
  String previewImport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tauchgänge importieren',
      one: '1 Tauchgang importieren',
    );
    return '$_temp0';
  }

  @override
  String get previewNothing => 'Nichts ausgewählt';

  @override
  String lastUsed(String product, String when) {
    return 'Zuletzt: $product, $when';
  }

  @override
  String get lastUsedToday => 'heute';

  @override
  String get lastUsedYesterday => 'gestern';

  @override
  String lastUsedDaysAgo(int days) {
    return 'vor $days Tagen';
  }

  @override
  String get previewSetSite => 'Tauchplatz für Ausgewählte setzen';

  @override
  String previewSiteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tauchplatz für $count Tauchgänge',
      one: 'Tauchplatz für 1 Tauchgang',
    );
    return '$_temp0';
  }

  @override
  String get previewSiteApply => 'Übernehmen';

  @override
  String get previewSiteRemove => 'Tauchplatz entfernen';

  @override
  String get previewCompare => 'Vergleichen';

  @override
  String get compareTitle => 'Tauchgänge vergleichen';

  @override
  String compareRowSpoken(String label, String fresh, String stored) {
    return '$label: Neu $fresh, Im Logbuch $stored';
  }

  @override
  String compareRowDiffers(String row) {
    return '$row, abweichend';
  }

  @override
  String get compareValueMissing => 'ohne Angabe';

  @override
  String compareChartSpoken(
    String freshDepth,
    String freshDuration,
    String storedDepth,
    String storedDuration,
  ) {
    return 'Profile im Vergleich. Neu: max. $freshDepth, Dauer $freshDuration. Im Logbuch: max. $storedDepth, Dauer $storedDuration.';
  }

  @override
  String get compareNew => 'Neu';

  @override
  String get compareStored => 'Im Logbuch';

  @override
  String get compareSource => 'Quelle';

  @override
  String get compareImport => 'Importieren';

  @override
  String get compareSkip => 'Nicht importieren';

  @override
  String importedSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tauchgänge importiert',
      one: '1 Tauchgang importiert',
    );
    return '$_temp0';
  }

  @override
  String importNotSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count konnten',
      one: '1 konnte',
    );
    return '$_temp0 nicht gespeichert werden.';
  }

  @override
  String get fitReading => 'Datei wird gelesen …';

  @override
  String get fitTooLarge => 'Die Datei ist zu groß (max. 10 MB).';

  @override
  String get fitUnreadable =>
      'Diese Datei konnte nicht gelesen werden. Ist es eine FIT-Datei aus der Suunto- oder Garmin-App?';

  @override
  String get fitNoDive =>
      'Die Datei enthält keinen Tauchgang (sondern z. B. Laufen oder Radfahren).';

  @override
  String get fitTimeout =>
      'Das Lesen hat zu lange gedauert. Die Datei ist möglicherweise beschädigt.';

  @override
  String previewSourceFile(String name) {
    return 'Aus Datei: $name';
  }

  @override
  String get settingsSectionEquipment => 'AUSRÜSTUNG';

  @override
  String get equipmentEmpty =>
      'Noch keine Ausrüstung. Standard-Teile werden neuen Tauchgängen automatisch zugeordnet.';

  @override
  String get equipmentAdd => 'Ausrüstung hinzufügen';

  @override
  String get equipmentEditTitle => 'Ausrüstung bearbeiten';

  @override
  String get equipmentKindField => 'Art';

  @override
  String get equipmentNameField => 'Bezeichnung';

  @override
  String get equipmentNameHint => 'Scubapro Hydros Pro';

  @override
  String get equipmentNotesField => 'Notiz';

  @override
  String get equipmentDefault => 'Standard';

  @override
  String get equipmentDefaultHint =>
      'Neue Tauchgänge bekommen dieses Teil automatisch.';

  @override
  String get equipmentNameMissing => 'Bitte eine Bezeichnung eingeben.';

  @override
  String get equipmentKindMissing => 'Bitte eine Art wählen.';

  @override
  String equipmentDeleteQuestion(String name) {
    return '$name löschen? Bei bisherigen Tauchgängen bleibt es eingetragen.';
  }

  @override
  String get equipmentKindSuit => 'Anzug';

  @override
  String get equipmentKindBcd => 'Jacket';

  @override
  String get equipmentKindRegulator => 'Atemregler';

  @override
  String get equipmentKindComputer => 'Tauchcomputer';

  @override
  String get equipmentKindTank => 'Flasche';

  @override
  String get equipmentKindMask => 'Maske';

  @override
  String get equipmentKindFins => 'Flossen';

  @override
  String get equipmentKindLight => 'Lampe';

  @override
  String get equipmentKindOther => 'Sonstiges';

  @override
  String get fieldWeight => 'Blei (kg)';

  @override
  String get fieldWeightImperial => 'Blei (lb)';

  @override
  String weightLastAt(String site, String weight) {
    return 'Zuletzt bei $site: $weight';
  }

  @override
  String get weightApply => 'Übernehmen';

  @override
  String get fieldEquipment => 'Ausrüstung';

  @override
  String get equipmentNoneInForm =>
      'Noch keine Ausrüstung. Lege sie im Profil an.';

  @override
  String get equipmentCreateLink => 'Ausrüstung anlegen';

  @override
  String get detailWeight => 'Blei';

  @override
  String get importedNew => 'Neu';

  @override
  String get importedNewSemantics => 'Neu importiert';

  @override
  String get feedbackBugEntry => 'Fehler melden';

  @override
  String get feedbackIdeaEntry => 'Verbesserung vorschlagen';

  @override
  String get feedbackBugField => 'Was ist passiert?';

  @override
  String get feedbackBugHint =>
      'z. B. Beim Übertragen vom EON Core bricht die App nach drei Tauchgängen ab.';

  @override
  String get feedbackBugMissing => 'Bitte beschreibe kurz, was passiert ist.';

  @override
  String get feedbackIdeaField => 'Deine Idee';

  @override
  String get feedbackIdeaHint =>
      'z. B. Ich würde gern die Sichtweite pro Tauchgang eintragen.';

  @override
  String get feedbackIdeaMissing => 'Bitte beschreibe deine Idee kurz.';

  @override
  String get feedbackAttachLog => 'Diagnose-Protokoll anhängen';

  @override
  String get feedbackAttachLogHint =>
      'Enthält keine Orte, Namen oder Gesundheitswerte.';

  @override
  String get feedbackViewLog => 'Protokoll ansehen';

  @override
  String get feedbackPrepare => 'Mail vorbereiten';

  @override
  String feedbackPrepareNote(String address) {
    return 'Deine Mail-App öffnet sich mit der Nachricht an $address. Gesendet wird erst, wenn du dort auf Senden tippst.';
  }

  @override
  String get feedbackNoMailTitle => 'Keine Mail-App gefunden';

  @override
  String feedbackNoMailBody(String address) {
    return 'Schreib an $address.';
  }

  @override
  String get feedbackCopyAddress => 'Adresse kopieren';

  @override
  String get feedbackAddressCopied => 'Adresse kopiert';

  @override
  String get feedbackClose => 'Schließen';

  @override
  String get healthIntro =>
      'DiveDown liest Tauchgänge deiner Apple Watch aus Apple Health: Tiefe, Wassertemperatur und Puls. DiveDown schreibt nichts in Apple Health.';

  @override
  String get healthDepthLimit =>
      'Apple Health erfasst Tiefen nur bis ca. 40 m.';

  @override
  String get healthDepthLimitImperial =>
      'Apple Health erfasst Tiefen nur bis ca. 130 ft.';

  @override
  String get healthPeriodTitle => 'ZEITRAUM';

  @override
  String healthPeriodSince(String date) {
    return 'Seit letztem Import (ab $date)';
  }

  @override
  String get healthPeriodYear => 'Letzte 12 Monate';

  @override
  String get healthSearch => 'Tauchgänge suchen';

  @override
  String get healthSearching => 'Suche in Apple Health …';

  @override
  String get healthNone => 'Keine Tauchgänge im gewählten Zeitraum gefunden.';

  @override
  String get healthNoneHint =>
      'Tauchgänge werden von der Apple Watch Ultra mit der App „Tiefe“ oder einer Tauch-App aufgezeichnet.';

  @override
  String get healthNoneAccess =>
      'Fehlt der Zugriff? Erlaube ihn in der Health-App → Profil → Apps → DiveDown.';

  @override
  String get healthNeedsNewerIos => 'Benötigt iOS 17 oder neuer.';

  @override
  String get healthFailed => 'Apple Health konnte nicht gelesen werden.';

  @override
  String healthSkippedNoDepth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Trainings ohne Tiefe übersprungen.',
      one: '1 Training ohne Tiefe übersprungen.',
    );
    return '$_temp0';
  }

  @override
  String get previewSourceHealth => 'Aus Apple Health';

  @override
  String get chipPulse => 'Puls';

  @override
  String get valuePulse => 'Puls';

  @override
  String get statsTitle => 'Statistik';

  @override
  String get statsEmpty =>
      'Noch keine Statistik. Sie entsteht mit deinen Tauchgängen.';

  @override
  String get statsRecords => 'REKORDE';

  @override
  String get statsDeepest => 'Tiefster Tauchgang';

  @override
  String get statsLongest => 'Längster Tauchgang';

  @override
  String get statsColdest => 'Kältestes Wasser';

  @override
  String get statsCountries => 'Länder';

  @override
  String statsDiveRef(String number, String site) {
    return '#$number · $site';
  }

  @override
  String get statsPerYear => 'PRO JAHR';

  @override
  String statsYearSpoken(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tauchgänge',
      one: '1 Tauchgang',
    );
    return '$year: $_temp0';
  }

  @override
  String get statsSites => 'TAUCHPLÄTZE';

  @override
  String statsTimes(int count) {
    return '$count×';
  }

  @override
  String get statsAir => 'LUFTVERBRAUCH';

  @override
  String statsAirLine(String average, String latest) {
    return 'Ø $average · zuletzt $latest';
  }

  @override
  String get statsAirNone =>
      'Für den Verlauf braucht es mindestens zwei Tauchgänge mit Flaschendruck und Flaschengröße.';

  @override
  String get fieldVisibility => 'Sichtweite';

  @override
  String get visibilityPoor => 'schlecht (< 5 m)';

  @override
  String get visibilityPoorImperial => 'schlecht (< 15 ft)';

  @override
  String get visibilityModerate => 'mittel (5–10 m)';

  @override
  String get visibilityModerateImperial => 'mittel (15–30 ft)';

  @override
  String get visibilityGood => 'gut (10–20 m)';

  @override
  String get visibilityGoodImperial => 'gut (30–65 ft)';

  @override
  String get visibilityExcellent => 'sehr gut (> 20 m)';

  @override
  String get visibilityExcellentImperial => 'sehr gut (> 65 ft)';

  @override
  String get visibilityShortPoor => 'Sicht schlecht';

  @override
  String get visibilityShortModerate => 'Sicht mittel';

  @override
  String get visibilityShortGood => 'Sicht gut';

  @override
  String get visibilityShortExcellent => 'Sicht sehr gut';

  @override
  String get fieldCurrent => 'Strömung';

  @override
  String get currentNone => 'keine';

  @override
  String get currentLight => 'leicht';

  @override
  String get currentModerate => 'mittel';

  @override
  String get currentStrong => 'stark';

  @override
  String get currentShortNone => 'keine Strömung';

  @override
  String get currentShortLight => 'Strömung leicht';

  @override
  String get currentShortModerate => 'Strömung mittel';

  @override
  String get currentShortStrong => 'Strömung stark';

  @override
  String get fieldDiveKinds => 'Tauchgangsart';

  @override
  String get diveKindReef => 'Riff';

  @override
  String get diveKindWreck => 'Wrack';

  @override
  String get diveKindWall => 'Steilwand';

  @override
  String get diveKindCave => 'Höhle';

  @override
  String get diveKindNight => 'Nacht';

  @override
  String get diveKindLake => 'See';

  @override
  String get diveKindTraining => 'Ausbildung';

  @override
  String get diveKindDrift => 'Drift';

  @override
  String get detailConditions => 'BEDINGUNGEN';

  @override
  String conditionsLastAt(String site, String conditions) {
    return 'Zuletzt bei $site: $conditions';
  }

  @override
  String visibilityDetail(String level) {
    return 'Sicht $level';
  }

  @override
  String get statsLoadError => 'Die Statistik konnte nicht geladen werden.';

  @override
  String get shareDiveTooltip => 'Tauchgang teilen';

  @override
  String get shareTitle => 'Tauchgang teilen';

  @override
  String get shareAction => 'Teilen';

  @override
  String get sharePickPhoto => 'Foto wählen';

  @override
  String get shareRemovePhoto => 'Foto entfernen';

  @override
  String get shareSize => 'Größe';

  @override
  String get shareOpacity => 'Deckkraft';

  @override
  String get sharePosition => 'Position';

  @override
  String get sharePositionTop => 'Oben';

  @override
  String get sharePositionMiddle => 'Mitte';

  @override
  String get sharePositionBottom => 'Unten';

  @override
  String shareSizeValue(int percent) {
    return 'Größe $percent Prozent';
  }

  @override
  String shareOpacityValue(int percent) {
    return 'Deckkraft $percent Prozent';
  }

  @override
  String get sharePreviewPhoto => 'Vorschau: Tauchangaben auf Foto';

  @override
  String get sharePreviewPlain => 'Vorschau: Tauchangaben auf farbiger Fläche';

  @override
  String shareCardSemantics(String position, int percent) {
    return 'Tauchangaben, Position $position, Größe $percent %';
  }

  @override
  String get sharePhotoFailed => 'Das Foto konnte nicht geöffnet werden.';

  @override
  String get shareFailed =>
      'Teilen hat nicht geklappt. Versuch es noch einmal.';

  @override
  String shareCardFallbackTitle(int number) {
    return 'Tauchgang #$number';
  }

  @override
  String get shareCardFallbackTitleNoNumber => 'Tauchgang';

  @override
  String get shareCardMax => 'max.';

  @override
  String get shareCardDuration => 'Dauer';

  @override
  String get shareCardWater => 'Wasser';

  @override
  String get shareCardBrand => 'DiveDown';

  @override
  String get settingsLanguage => 'Sprache';

  @override
  String get settingsLanguageSystem => 'Wie Gerät';

  @override
  String get units => 'Einheiten';

  @override
  String get unitsMetric => 'Metrisch';

  @override
  String get unitsImperial => 'Imperial';

  @override
  String get unitsMetricHint => 'm, bar, °C, kg';

  @override
  String get unitsImperialHint => 'ft, psi, °F, lb';

  @override
  String get formatDate => 'dd.MM.yyyy';

  @override
  String get formatShortDate => 'dd.MM.';

  @override
  String get formatSpokenDate => 'd. MMMM';

  @override
  String get decimalSeparator => ',';

  @override
  String get gasAir => 'Luft';

  @override
  String get feedbackSubjectBug => 'DiveDown: Fehler';

  @override
  String get feedbackSubjectIdea => 'DiveDown: Verbesserungsvorschlag';

  @override
  String get backupFilePrefix => 'DiveDown-Sicherung';

  @override
  String get diagnosticsFilePrefix => 'DiveDown-Diagnose';

  @override
  String get fieldPartners => 'Tauchpartner';

  @override
  String get partnerAddField => 'Name hinzufügen';

  @override
  String partnerCreateAs(String name, String role) {
    return '‚$name‘ als $role anlegen';
  }

  @override
  String partnerRemove(String name, String role) {
    return '$name, $role, entfernen';
  }

  @override
  String get partnerRoleBuddy => 'Buddy';

  @override
  String get partnerRoleGuide => 'Guide';

  @override
  String get sectionPartners => 'TAUCHPARTNER';

  @override
  String get partnersEmpty =>
      'Noch keine Tauchpartner. Du legst sie beim Tauchgang an.';

  @override
  String get partnerEditTitle => 'Tauchpartner bearbeiten';

  @override
  String get partnerNameField => 'Name';

  @override
  String get partnerNameMissing => 'Bitte einen Namen eingeben.';

  @override
  String get partnerNameTaken => 'Diesen Tauchpartner gibt es schon.';

  @override
  String partnerDeleteQuestion(String name) {
    return '$name löschen? Bei bisherigen Tauchgängen bleibt der Name stehen.';
  }

  @override
  String partnerWithRole(String name, String role) {
    return '$name · $role';
  }

  @override
  String get sectionCertifications => 'TAUCHSCHEINE';

  @override
  String get certificationsEmpty => 'Noch keine Tauchscheine eingetragen.';

  @override
  String get certificationAdd => 'Tauchschein hinzufügen';

  @override
  String get certificationNewTitle => 'Neuer Tauchschein';

  @override
  String get certificationEditTitle => 'Tauchschein bearbeiten';

  @override
  String get certificationOrgField => 'Organisation (z. B. PADI, SSI, CMAS)';

  @override
  String get certificationNameField => 'Stufe / Bezeichnung (z. B. AOWD)';

  @override
  String get certificationNumberField => 'Nummer (optional)';

  @override
  String get certificationDateField => 'Ausgestellt am (optional)';

  @override
  String get certificationDatePick => 'Datum wählen';

  @override
  String get certificationDateClear => 'Datum entfernen';

  @override
  String get certificationNotesField => 'Notiz (optional)';

  @override
  String get certificationOrgMissing => 'Bitte eine Organisation eingeben.';

  @override
  String get certificationNameMissing =>
      'Bitte eine Stufe oder Bezeichnung eingeben.';

  @override
  String certificationDeleteQuestion(String name) {
    return 'Tauchschein ‚$name‘ löschen?';
  }

  @override
  String get certificationCardField => 'Kartenbild (optional)';

  @override
  String get certificationCardHint =>
      'Speichere ein Foto oder eine geteilte Karte (z. B. aus der PADI-App) offline. Ort und Kameradaten werden nicht übernommen.';

  @override
  String get certificationCardPick => 'Kartenbild wählen';

  @override
  String get certificationCardChange => 'Bild ändern';

  @override
  String get certificationCardRemove => 'Bild entfernen';

  @override
  String get certificationCardShow => 'Karte im Vollbild zeigen';

  @override
  String get certificationCardTooLarge => 'Das Bild ist zu groß.';

  @override
  String get certificationCardUnreadable =>
      'Dieses Bild konnte nicht gelesen werden.';

  @override
  String get certificationCardZoomHint => 'Mit zwei Fingern zoomen';

  @override
  String get detailSurfaceInterval => 'Oberflächenpause';

  @override
  String get detailPreviousDive => 'Vorheriger Tauchgang';

  @override
  String get detailNextDive => 'Nächster Tauchgang';

  @override
  String get detailOpenMap => 'Auf Karte öffnen';

  @override
  String get statsWorldMap => 'TAUCHORTE';

  @override
  String statsMapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Orte auf der Karte',
      one: '1 Ort auf der Karte',
    );
    return '$_temp0';
  }

  @override
  String get logbookSearchAction => 'Tauchgänge suchen';

  @override
  String get logbookSearchHint => 'Tauchplatz, Notiz, Partner …';

  @override
  String get logbookSearchClear => 'Suche zurücksetzen';

  @override
  String get logbookFilterAllYears => 'Alle Jahre';

  @override
  String get logbookFilterRatingHigh => 'Ab 4 ★';

  @override
  String get logbookFilterEmpty => 'Keine Tauchgänge passen zur Suche.';

  @override
  String get logbookFilterReset => 'Filter zurücksetzen';

  @override
  String logbookFilterCount(int shown, int total) {
    return '$shown von $total';
  }

  @override
  String get exportEntry => 'Logbuch exportieren';

  @override
  String get exportSheetTitle => 'Logbuch exportieren';

  @override
  String get exportCsvTitle => 'CSV-Tabelle';

  @override
  String get exportCsvSubtitle => 'Für Excel, Numbers und eigene Auswertungen';

  @override
  String get exportUddfTitle => 'UDDF-Tauchdatei';

  @override
  String get exportUddfSubtitle =>
      'Offener Standard inkl. Tiefenprofilen für andere Tauch-Apps';

  @override
  String get exportEmpty => 'Noch keine Tauchgänge zum Exportieren.';

  @override
  String get exportFailed =>
      'Export hat nicht geklappt. Versuch es noch einmal.';

  @override
  String get exportFilePrefix => 'DiveDown-Export';

  @override
  String get previewSetPartners => 'Tauchpartner für Ausgewählte';

  @override
  String get previewSetEquipment => 'Ausrüstung für Ausgewählte';

  @override
  String previewPartnersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tauchpartner für $count Tauchgänge',
      one: 'Tauchpartner für 1 Tauchgang',
    );
    return '$_temp0';
  }

  @override
  String previewEquipmentTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ausrüstung für $count Tauchgänge',
      one: 'Ausrüstung für 1 Tauchgang',
    );
    return '$_temp0';
  }

  @override
  String get previewUseDefaultEquipment => 'Standard-Ausrüstung wählen';

  @override
  String get previewApply => 'Übernehmen';

  @override
  String get previewClearSelection => 'Auswahl leeren';

  @override
  String previewEquipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Ausrüstungsteile',
      one: '1 Ausrüstungsteil',
    );
    return '$_temp0';
  }
}
