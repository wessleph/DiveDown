// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'DiveDown';

  @override
  String get navLogbook => 'Logbook';

  @override
  String get navImport => 'Import';

  @override
  String get navProfile => 'Profile';

  @override
  String get navSettings => 'Settings';

  @override
  String get retry => 'Try again';

  @override
  String get cancel => 'Cancel';

  @override
  String get delete => 'Delete';

  @override
  String get undo => 'Undo';

  @override
  String get save => 'Save';

  @override
  String get valueMissing => '—';

  @override
  String get startupError => 'The logbook could not be opened.';

  @override
  String get settingsLicences => 'Open source licences';

  @override
  String get settingsSectionDiver => 'DIVER';

  @override
  String get settingsSectionDevices => 'DEVICES';

  @override
  String get settingsSectionAppearance => 'APPEARANCE';

  @override
  String get settingsSectionAbout => 'ABOUT DIVEDOWN';

  @override
  String get settingsSectionData => 'DATA';

  @override
  String get settingsSectionHelp => 'HELP';

  @override
  String get diagnosticsTitle => 'Share diagnostic logs';

  @override
  String get diagnosticsInfo =>
      'Help find bugs: send the log to the developer. It contains no places, names or health data.';

  @override
  String get diagnosticsEmpty => 'No log entries yet.';

  @override
  String diagnosticsMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '… $countString more lines',
      one: '… 1 more line',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsShare => 'Share';

  @override
  String get diagnosticsHint => 'Email works best.';

  @override
  String get diagnosticsFailed => 'The log could not be shared.';

  @override
  String get sendLogs => 'Send logs to developer';

  @override
  String get backupEntry => 'Back up logbook';

  @override
  String get restoreEntry => 'Restore logbook';

  @override
  String get backupInfo =>
      'Creates a file with all your dives. Save it, for example, in “Files” or email it to yourself.';

  @override
  String get backupWarning =>
      'The file is not encrypted and contains health data (heart rate).';

  @override
  String get backupCreate => 'Create backup';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupFailed => 'The backup could not be created.';

  @override
  String restoreSummary(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Backup from $date · $count dives',
      one: 'Backup from $date · 1 dive',
    );
    return '$_temp0';
  }

  @override
  String get restoreReplaceInfo =>
      'Your current logbook will be replaced. A copy is made automatically first.';

  @override
  String get restoreAction => 'Restore';

  @override
  String get restoreRunning => 'Restoring logbook …';

  @override
  String get restoreDone => 'Restored';

  @override
  String get restoreInvalid => 'This file is not a valid DiveDown backup.';

  @override
  String get restoreCorrupt => 'The backup is damaged and cannot be used.';

  @override
  String get restoreNewer =>
      'This backup comes from a newer version of DiveDown. Please update the app first.';

  @override
  String get restoreTooLarge => 'The file is too large for a DiveDown backup.';

  @override
  String get restoreFailed => 'Restore failed. Your logbook is unchanged.';

  @override
  String get restoreFailedDamaged =>
      'Restore failed. Your previous logbook could not be brought back. A copy is still on this device. Do not delete the app, and contact the developer.';

  @override
  String get restoreFailedNoCopy =>
      'Restore failed. Your previous logbook cannot be read. Do not delete the app, and contact the developer.';

  @override
  String get saveFailed =>
      'Saving failed. Your entries are still here. Try again.';

  @override
  String get changeFailed => 'Change not saved. Try again.';

  @override
  String get undoFailed => 'The dive is still deleted. Try again.';

  @override
  String get deleteFailed =>
      'Deleting failed. The dive is still here. Try again.';

  @override
  String get storageFull =>
      'Not enough storage. Free up some space and try again.';

  @override
  String get reminderNever => 'No backup yet.';

  @override
  String reminderLast(int days) {
    return 'Last backup $days days ago.';
  }

  @override
  String get reminderAction => 'Back up now';

  @override
  String get reminderDismiss => 'Hide reminder';

  @override
  String get settingsName => 'Name';

  @override
  String get settingsRenameTitle => 'Change name';

  @override
  String get settingsStartNumber => 'Numbering starts at';

  @override
  String get settingsStartNumberHint => 'For dives from earlier logbooks';

  @override
  String get settingsStartNumberInvalid =>
      'Please enter a number from 1 to 9999.';

  @override
  String get settingsShiftTitle => 'Shift numbers?';

  @override
  String settingsShiftBody(int from, int to, int newFrom, int newTo) {
    return '#$from–#$to become #$newFrom–#$newTo.';
  }

  @override
  String get settingsShift => 'Shift';

  @override
  String get settingsNoDevices => 'No dive computer connected yet.';

  @override
  String get settingsConnectDevice => 'Connect dive computer';

  @override
  String settingsLastDive(String date) {
    return 'Last: $date';
  }

  @override
  String get settingsNoDivesYet => 'No dives yet';

  @override
  String settingsForgetTooltip(String name) {
    return 'Forget $name';
  }

  @override
  String settingsForgetTitle(String name) {
    return 'Forget $name?';
  }

  @override
  String get settingsForgetBody =>
      'The next transfer will read all dives again; duplicates are detected.';

  @override
  String get settingsForget => 'Forget';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String settingsLibdc(String version) {
    return 'libdivecomputer $version';
  }

  @override
  String get settingsLicence => 'Licence: GPL-3.0-or-later';

  @override
  String get settingsPrivacy => 'Privacy policy';

  @override
  String get settingsSource => 'Source code';

  @override
  String siteUseNew(String name) {
    return 'Use ‘$name’ as a new dive site';
  }

  @override
  String get welcomeTitle => 'Welcome to DiveDown';

  @override
  String get welcomeBody =>
      'Who is diving? You can change the name later in the settings.';

  @override
  String get welcomeName => 'Name';

  @override
  String get welcomeNameMissing => 'Please enter a name.';

  @override
  String get welcomeStart => 'Let’s go';

  @override
  String get welcomeLocalOnly => 'All data stays on this device.';

  @override
  String get tourEntry => 'Take the tour';

  @override
  String get tourBack => 'Back';

  @override
  String get tourNext => 'Next';

  @override
  String get tourDone => 'Done';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourClose => 'Close';

  @override
  String tourPage(int page, int count) {
    return '$page of $count';
  }

  @override
  String tourPageSpoken(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String get tourAddTitle => 'Adding dives';

  @override
  String get tourAddManual => 'By hand';

  @override
  String get tourAddManualText =>
      'In the logbook, tap the plus at the top right, then ‘Add manually’.';

  @override
  String get tourAddComputer => 'Dive computer';

  @override
  String get tourAddComputerText =>
      'In the logbook, tap the plus at the top right and transfer your dives via Bluetooth.';

  @override
  String get tourAddFit => 'FIT file';

  @override
  String get tourAddFitText =>
      'Import files from the Suunto app or from Garmin.';

  @override
  String get tourAddHealth => 'Apple Health';

  @override
  String get tourAddHealthText =>
      'Import dives from your Apple Watch. Requires iOS 17 or later.';

  @override
  String get tourLogbookTitle => 'Logbook and statistics';

  @override
  String get tourLogbookList => 'Logbook';

  @override
  String get tourLogbookListText =>
      'All your dives are listed here, the newest at the top. Tap a dive to see everything about it and step to the previous or next one.';

  @override
  String get tourLogbookSearch => 'Search and filters';

  @override
  String get tourLogbookSearchText =>
      'Search by dive site, notes or dive partner, and filter by year, dive type or rating.';

  @override
  String get tourLogbookStats => 'Statistics and world map';

  @override
  String get tourLogbookStatsText =>
      'Under ‘Statistics’ you see your offline world map, records, years and dive sites.';

  @override
  String get tourProfileTitle => 'Your dive profile';

  @override
  String get tourProfileIntro =>
      'For dives with recorded measurements you can see more:';

  @override
  String get tourProfileValues => 'Values';

  @override
  String get tourProfileValuesText =>
      'Tap the curve to see depth and other values at that moment.';

  @override
  String get tourProfileLayers => 'Layers';

  @override
  String get tourProfileLayersText =>
      'Show temperature, tank pressure, air consumption or heart rate when these values exist.';

  @override
  String get tourProfileFullscreen => 'Full screen';

  @override
  String get tourProfileFullscreenText =>
      'Tap ‘Full screen’. Zoom into the curve with two fingers.';

  @override
  String get tourProfileNote => 'All values are for display only.';

  @override
  String get tourShareTitle => 'Sharing a dive';

  @override
  String get tourShareImage => 'Create an image';

  @override
  String get tourShareImageText =>
      'Open a dive and tap the share icon at the top.';

  @override
  String get tourSharePhoto => 'Your own photo';

  @override
  String get tourSharePhotoText =>
      'Pick a photo as the background and move the card with the dive details to the right spot.';

  @override
  String get tourShareSend => 'Share';

  @override
  String get tourShareSendText =>
      'You decide which app you use to send the image.';

  @override
  String get tourGearTitle => 'Profile, equipment and certs';

  @override
  String get tourGearAdd => 'Equipment';

  @override
  String get tourGearAddText => 'Enter your equipment under ‘Profile’.';

  @override
  String get tourGearDefault => 'Default';

  @override
  String get tourGearDefaultText =>
      'Items marked ‘Default’ are added to new dives automatically.';

  @override
  String get tourGearWeight => 'Weight';

  @override
  String get tourGearWeightText =>
      'Enter your weight for each dive. Next time at the same site you will see how much it was.';

  @override
  String get tourGearPartners => 'Dive partners';

  @override
  String get tourGearPartnersText =>
      'Enter who was with you on the dive. You add new people there as a buddy or guide.';

  @override
  String get tourGearCerts => 'Certifications';

  @override
  String get tourGearCertsText =>
      'Store your diving certifications with a card image (e.g. from the PADI app) and number offline under ‘Profile’ in CERTIFICATIONS.';

  @override
  String get tourSafeTitle => 'Backup, export and help';

  @override
  String get tourSafeBackup => 'Back up';

  @override
  String get tourSafeBackupText =>
      'Your data is only on this device. In the settings (gear under ‘Profile’), tap ‘Back up logbook’ regularly.';

  @override
  String get tourSafeRestore => 'Restore';

  @override
  String get tourSafeRestoreText =>
      '‘Restore logbook’ brings a backup back, even on a new phone.';

  @override
  String get tourSafeExport => 'Export';

  @override
  String get tourSafeExportText =>
      'With ‘Export logbook’ you share your logbook as a CSV spreadsheet or in the open UDDF format with depth profiles.';

  @override
  String get tourSafeHelp => 'Help';

  @override
  String get tourSafeHelpText =>
      'In the settings under HELP you can report a bug, suggest an improvement or take this tour again.';

  @override
  String get logbookEmptyTitle => 'No dives yet';

  @override
  String get logbookEmptyBody =>
      'Import from your dive computer or add a dive by hand.';

  @override
  String get logbookManualEntry => 'Add manually';

  @override
  String get addDive => 'Add dive';

  @override
  String get logbookLoadError => 'The logbook could not be loaded.';

  @override
  String get noSite => 'No dive site';

  @override
  String logbookTileDives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'dives',
      one: 'dive',
    );
    return '$_temp0';
  }

  @override
  String get logbookTileUnderwater => 'underwater';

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

    return 'Dive $numberString';
  }

  @override
  String depthSpoken(String depth) {
    return '$depth metres';
  }

  @override
  String feetSpoken(int feet) {
    String _temp0 = intl.Intl.pluralLogic(
      feet,
      locale: localeName,
      other: '$feet feet',
      one: '1 foot',
    );
    return '$_temp0';
  }

  @override
  String durationSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutes',
      one: '1 minute',
    );
    return '$_temp0';
  }

  @override
  String get sourceDiveComputer => 'Dive computer';

  @override
  String get sourceFit => 'File';

  @override
  String get sourceAppleHealth => 'Apple Watch';

  @override
  String get sourceManual => 'By hand';

  @override
  String get sourceSpokenDiveComputer => 'from the dive computer';

  @override
  String get sourceSpokenFit => 'from a file';

  @override
  String get sourceSpokenAppleHealth => 'from the Apple Watch';

  @override
  String get sourceSpokenManual => 'entered by hand';

  @override
  String get diveDeleted => 'Dive deleted.';

  @override
  String get detailEdit => 'Edit';

  @override
  String get detailAddSite => 'Add dive site';

  @override
  String get detailNotFound => 'This dive no longer exists.';

  @override
  String get detailLoadError => 'The dive could not be loaded.';

  @override
  String get diagnosticsReadError => 'The log could not be read.';

  @override
  String get metricMaxDepth => 'Max. depth';

  @override
  String get metricDuration => 'Duration';

  @override
  String get metricAvgDepth => 'Avg. depth';

  @override
  String get metricMinTemperature => 'Water temp. min';

  @override
  String get metricPressure => 'Pressure';

  @override
  String get metricSac => 'Avg. SAC';

  @override
  String get metricGas => 'Gas';

  @override
  String get metricWaterType => 'Water type';

  @override
  String get waterSalt => 'Salt water';

  @override
  String get waterFresh => 'Fresh water';

  @override
  String get sacNeedsPressure =>
      'Air consumption needs the tank pressure and the tank size.';

  @override
  String get sacAddTankSize => 'Enter tank size';

  @override
  String get estimatedProfile => 'Estimated profile';

  @override
  String profileSemantics(String depth, String time, String duration) {
    return 'Depth profile: max. $depth after $time, duration $duration';
  }

  @override
  String get metricWater => 'Water';

  @override
  String get metricTank => 'Tank';

  @override
  String get sacMeasured => 'measured';

  @override
  String sacEstimatedFrom(String pressure) {
    return 'estimated from $pressure';
  }

  @override
  String get chipTemperature => 'Temperature';

  @override
  String get chipAir => 'Tank pressure';

  @override
  String get chipAirEstimated => 'Tank pressure (estimated)';

  @override
  String get chipSac => 'Air consumption';

  @override
  String get chipLayersSpoken => 'Chart layers';

  @override
  String profileAxesLimit(String name) {
    return 'At most two values with their own axis. “$name” is now off.';
  }

  @override
  String get valueTime => 'Time';

  @override
  String get valueDepth => 'Depth';

  @override
  String get valueTemperature => 'Temperature';

  @override
  String get valueNdl => 'NDL';

  @override
  String get valueAmbient => 'Ambient';

  @override
  String get valueAirNow => 'Air now';

  @override
  String get valueTankLeft => 'Left in the tank';

  @override
  String get valueUsed => 'Used so far';

  @override
  String valueAbout(String value) {
    return 'approx. $value';
  }

  @override
  String airEstimateNote(String pressure, String volume) {
    return 'Air values estimated from start and end pressure ($pressure, $volume)';
  }

  @override
  String get airEnterPressure => 'Enter start and end pressure';

  @override
  String get profileDisclaimer =>
      'Values from the dive computer, for display only.';

  @override
  String get profileDisclaimerEstimated =>
      'Values from the dive computer, for display only. Air is estimated because no tank pressure was recorded.';

  @override
  String get profileShowTable => 'Show as table';

  @override
  String get profileFullscreen => 'Full screen';

  @override
  String get profileFullscreenClose => 'Close';

  @override
  String profileRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get profileTableTitle => 'Values per minute';

  @override
  String get tanksTitle => 'Tanks';

  @override
  String tankNumber(int number) {
    return 'Tank $number';
  }

  @override
  String get eventsTitle => 'Events';

  @override
  String eventWarningSpoken(String event) {
    return 'Warning: $event';
  }

  @override
  String get equipmentDeletedSuffix => '(deleted)';

  @override
  String get eventGasChange => 'Gas switch';

  @override
  String get eventAscent => 'Ascent too fast';

  @override
  String get eventSafetyStop => 'Safety stop';

  @override
  String get eventDeco => 'Deco stop';

  @override
  String get eventDeepStop => 'Deep stop';

  @override
  String get eventCeiling => 'Deco ceiling broken';

  @override
  String get eventViolation => 'Limit exceeded';

  @override
  String get eventBookmark => 'Bookmark';

  @override
  String get eventSurface => 'Surfaced';

  @override
  String get eventRbt => 'Remaining bottom time';

  @override
  String get eventAirTime => 'Air time';

  @override
  String get eventMaxDepth => 'Maximum depth';

  @override
  String get eventDiveTime => 'Dive time';

  @override
  String get eventWorkload => 'High breathing workload';

  @override
  String get eventTransmitter => 'Transmitter warning';

  @override
  String get eventTissueLevel => 'Tissue saturation';

  @override
  String get eventHeading => 'Compass heading';

  @override
  String get eventFloor => 'Depth limit';

  @override
  String get eventOlf => 'Oxygen exposure';

  @override
  String get eventPo2 => 'Oxygen partial pressure';

  @override
  String get eventRgbm => 'RGBM warning';

  @override
  String eventUnknown(String code) {
    return 'Event ($code)';
  }

  @override
  String get notesTitle => 'Notes';

  @override
  String ratingSpoken(int stars) {
    return 'Rating: $stars of 5 stars';
  }

  @override
  String get deleteDialogTitle => 'Delete dive?';

  @override
  String get formNewTitle => 'Add dive';

  @override
  String get formEditTitle => 'Edit dive';

  @override
  String get fieldSite => 'Dive site';

  @override
  String get fieldDate => 'Date';

  @override
  String get fieldStartTime => 'Start time';

  @override
  String get fieldDuration => 'Duration (min)';

  @override
  String get fieldMaxDepth => 'Max. depth (m)';

  @override
  String get fieldMaxDepthImperial => 'Max. depth (ft)';

  @override
  String get fieldAvgDepth => 'Avg. depth (m)';

  @override
  String get fieldAvgDepthImperial => 'Avg. depth (ft)';

  @override
  String get fieldTemperature => 'Water temp. (°C)';

  @override
  String get fieldTemperatureImperial => 'Water temp. (°F)';

  @override
  String get fieldTankVolume => 'Tank (l)';

  @override
  String get fieldTankVolumeImperial => 'Tank (cuft)';

  @override
  String get fieldWorkingPressure => 'Working pressure (psi)';

  @override
  String get fieldStartPressure => 'Start pressure (bar)';

  @override
  String get fieldStartPressureImperial => 'Start pressure (psi)';

  @override
  String get fieldEndPressure => 'End pressure (bar)';

  @override
  String get fieldEndPressureImperial => 'End pressure (psi)';

  @override
  String get fieldO2 => 'O₂ (%)';

  @override
  String get fieldWaterType => 'Water type';

  @override
  String get fieldNotes => 'Notes';

  @override
  String get fieldRating => 'Rating';

  @override
  String ratingStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stars',
      one: '1 star',
    );
    return '$_temp0';
  }

  @override
  String requiredField(String label) {
    return '$label *';
  }

  @override
  String get discardTitle => 'Discard changes?';

  @override
  String get discard => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get errorRequired => 'Please fill in.';

  @override
  String get errorNotANumber => 'Please enter a number.';

  @override
  String get errorDateInFuture => 'The date cannot be in the future.';

  @override
  String get errorDuration => 'Duration must be between 1 and 1,440 min.';

  @override
  String get errorDepth => 'Depth must be between 0 and 350 m.';

  @override
  String get errorDepthImperial => 'Depth must be between 0 and 1,148 ft.';

  @override
  String get errorAvgDepthAboveMax =>
      'The average depth cannot be greater than the max. depth.';

  @override
  String get errorTemperature => 'Temperature must be between −5 and 45 °C.';

  @override
  String get errorTemperatureImperial =>
      'Temperature must be between 23 and 113 °F.';

  @override
  String get errorVolume => 'The tank size must be between 0 and 30 l.';

  @override
  String get errorVolumeImperial =>
      'Tank size and working pressure do not match.';

  @override
  String get errorVolumeNotPositive => 'The tank size must be greater than 0.';

  @override
  String get errorWorkingPressure =>
      'Working pressure must be between 1 and 5,801 psi.';

  @override
  String get errorPressure => 'Pressure must be between 0 and 400 bar.';

  @override
  String get errorPressureImperial =>
      'Pressure must be between 0 and 5,801 psi.';

  @override
  String get errorEndPressure =>
      'The end pressure must be lower than the start pressure.';

  @override
  String get errorO2 => 'The O₂ share must be between 1 and 100 %.';

  @override
  String get errorWeight => 'Weight must be between 0 and 40 kg.';

  @override
  String get errorWeightImperial => 'Weight must be between 0 and 88 lb.';

  @override
  String get importSourceComputer => 'Dive computer';

  @override
  String get importSourceComputerHint => 'Transfer via Bluetooth';

  @override
  String get importSourceFit => 'FIT file';

  @override
  String get importSourceFitHint => 'File from the Suunto app or Garmin';

  @override
  String get importSourceHealth => 'Apple Health';

  @override
  String get importSourceHealthHint => 'Dives from your Apple Watch';

  @override
  String get importComingSoon => 'Coming in one of the next updates.';

  @override
  String get btOff => 'Bluetooth is turned off.';

  @override
  String get btTurnOn => 'Turn on Bluetooth';

  @override
  String get btTurnOnIos => 'Turn on Bluetooth in Control Center.';

  @override
  String get btExplain =>
      'DiveDown needs Bluetooth to load dives from your dive computer. No other devices are stored.';

  @override
  String get btContinue => 'Continue';

  @override
  String get btDenied =>
      'Without Bluetooth permission, DiveDown cannot find dive computers.';

  @override
  String get btOpenSettings => 'Open settings';

  @override
  String get scanPairHintEonCore =>
      'Turn on Bluetooth on the dive computer: EON Core → Settings → Connectivity → Pair.';

  @override
  String get scanHintSuuntoWatch =>
      'Suunto Ocean and Nautic (experimental): Close the Suunto app completely and move the watch briefly.';

  @override
  String get scanRunning => 'Searching for dive computers …';

  @override
  String get scanStop => 'Stop';

  @override
  String get scanAgain => 'Search again';

  @override
  String get scanNothing => 'No dive computer found.';

  @override
  String get scanCheckBluetooth =>
      'Is Bluetooth on the dive computer turned on?';

  @override
  String get scanCheckDistance => 'Is the dive computer close to the phone?';

  @override
  String get scanCheckSuuntoApp =>
      'Close the Suunto app completely. Otherwise it keeps the connection to the EON Core, even in the background.';

  @override
  String get scanCheckSuuntoWatch =>
      'Suunto Ocean or Nautic: Is the watch connected to another phone? Turn off Bluetooth there.';

  @override
  String get scanKnown => 'Known';

  @override
  String get scanExperimental =>
      'Experimental: Check the dives after the transfer.';

  @override
  String get scanUnsupported => 'This model is not supported directly.';

  @override
  String get scanUseFit => 'Use the import via FIT file.';

  @override
  String get scanFitGuide => 'To the FIT guide';

  @override
  String get fitGuideTitle => 'How to export from the Suunto app';

  @override
  String get fitGuideSteps =>
      '1. Open the Suunto app and choose the dive.\n2. Tap ⋯ → ‘Export’ or ‘Share’ and choose FIT.\n3. Choose DiveDown, or save the file and open it here.';

  @override
  String get ok => 'OK';

  @override
  String transferConnecting(String name) {
    return 'Connecting to $name …';
  }

  @override
  String transferFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new dives found …',
      one: '1 new dive found …',
    );
    return '$_temp0';
  }

  @override
  String get transferKeepClose =>
      'Keep the dive computer close. This can take a few minutes.';

  @override
  String get transferWatchDuration =>
      'Keep the watch next to the phone and DiveDown open. With many dives this can take more than 30 minutes.';

  @override
  String get transferWatchCode =>
      'If the phone asks for a code, enter the code shown on the watch. Do not open the Suunto app in the meantime.';

  @override
  String get transferUpToDate =>
      'All up to date. No new dives on the dive computer.';

  @override
  String get transferDone => 'Done';

  @override
  String get transferLost => 'The connection was lost.';

  @override
  String get transferPairingFailed =>
      'Pairing with the dive computer did not work.';

  @override
  String get transferPairingHint =>
      'Connect again and enter the code shown on the dive computer. If that fails too, remove it in the phone’s Bluetooth settings and try once more. You may then have to pair a Suunto watch again in the Suunto app as well.';

  @override
  String transferPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dives were transferred.',
      one: '1 dive was transferred.',
    );
    return '$_temp0';
  }

  @override
  String get transferCheckReceived => 'Check transferred dives';

  @override
  String get transferReconnect => 'Connect again';

  @override
  String get transferCancelled => 'Transfer cancelled.';

  @override
  String get transferFailed => 'The transfer failed.';

  @override
  String errorCode(String code) {
    return 'Error code: $code';
  }

  @override
  String get pinTitle => 'Enter code';

  @override
  String pinBody(String name, String id) {
    return '$name (••$id) is asking for a code. Enter the code shown on the dive computer.';
  }

  @override
  String get pinField => 'Code';

  @override
  String get pinConfirm => 'Confirm';

  @override
  String get pinTimeout => 'Time is up. Please connect again.';

  @override
  String get serialTitle => 'Different serial number';

  @override
  String serialBody(String product) {
    return 'This device reports a different serial number than your saved ‘$product’. If you do not know the device, cancel.';
  }

  @override
  String get serialUseAsNew => 'Use as a new device';

  @override
  String previewSourceComputer(String name) {
    return 'From dive computer: $name';
  }

  @override
  String previewSimilar(String date, String depth, String duration) {
    return 'Similar dive exists ($date, $depth, $duration)';
  }

  @override
  String get previewSimilarInList => 'Similar dive in this list';

  @override
  String get previewSimilarPlain => 'Similar dive exists';

  @override
  String get previewSameIdOtherData => 'Same ID, but different data';

  @override
  String previewValuesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Implausible readings were removed from $count dives.',
      one: 'Implausible readings were removed from 1 dive.',
    );
    return '$_temp0';
  }

  @override
  String get previewAlreadyThere => 'Already in the logbook';

  @override
  String get previewRejected => 'Implausible values, cannot be imported.';

  @override
  String previewImport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count dives',
      one: 'Import 1 dive',
    );
    return '$_temp0';
  }

  @override
  String get previewNothing => 'Nothing selected';

  @override
  String lastUsed(String product, String when) {
    return 'Last: $product, $when';
  }

  @override
  String get lastUsedToday => 'today';

  @override
  String get lastUsedYesterday => 'yesterday';

  @override
  String lastUsedDaysAgo(int days) {
    return '$days days ago';
  }

  @override
  String get previewSetSite => 'Set dive site for selected';

  @override
  String previewSiteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dive site for $count dives',
      one: 'Dive site for 1 dive',
    );
    return '$_temp0';
  }

  @override
  String get previewSiteApply => 'Apply';

  @override
  String get previewSiteRemove => 'Remove dive site';

  @override
  String get previewCompare => 'Compare';

  @override
  String get compareTitle => 'Compare dives';

  @override
  String compareRowSpoken(String label, String fresh, String stored) {
    return '$label: new $fresh, in the logbook $stored';
  }

  @override
  String compareRowDiffers(String row) {
    return '$row, different';
  }

  @override
  String get compareValueMissing => 'not given';

  @override
  String compareChartSpoken(
    String freshDepth,
    String freshDuration,
    String storedDepth,
    String storedDuration,
  ) {
    return 'Profiles compared. New: max. $freshDepth, duration $freshDuration. In the logbook: max. $storedDepth, duration $storedDuration.';
  }

  @override
  String get compareNew => 'New';

  @override
  String get compareStored => 'In the logbook';

  @override
  String get compareSource => 'Source';

  @override
  String get compareImport => 'Import';

  @override
  String get compareSkip => 'Don’t import';

  @override
  String importedSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dives imported',
      one: '1 dive imported',
    );
    return '$_temp0';
  }

  @override
  String importNotSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count could',
      one: '1 could',
    );
    return '$_temp0 not be saved.';
  }

  @override
  String get fitReading => 'Reading file …';

  @override
  String get fitTooLarge => 'The file is too large (max. 10 MB).';

  @override
  String get fitUnreadable =>
      'This file could not be read. Is it a FIT file from the Suunto or Garmin app?';

  @override
  String get fitNoDive =>
      'The file contains no dive (but, for example, running or cycling).';

  @override
  String get fitTimeout => 'Reading took too long. The file may be damaged.';

  @override
  String previewSourceFile(String name) {
    return 'From file: $name';
  }

  @override
  String get settingsSectionEquipment => 'EQUIPMENT';

  @override
  String get equipmentEmpty =>
      'No equipment yet. Default items are added to new dives automatically.';

  @override
  String get equipmentAdd => 'Add equipment';

  @override
  String get equipmentEditTitle => 'Edit equipment';

  @override
  String get equipmentKindField => 'Type';

  @override
  String get equipmentNameField => 'Name';

  @override
  String get equipmentNameHint => 'Scubapro Hydros Pro';

  @override
  String get equipmentNotesField => 'Note';

  @override
  String get equipmentDefault => 'Default';

  @override
  String get equipmentDefaultHint => 'New dives get this item automatically.';

  @override
  String get equipmentNameMissing => 'Please enter a name.';

  @override
  String get equipmentKindMissing => 'Please choose a type.';

  @override
  String equipmentDeleteQuestion(String name) {
    return 'Delete $name? It stays on earlier dives.';
  }

  @override
  String get equipmentKindSuit => 'Suit';

  @override
  String get equipmentKindBcd => 'BCD';

  @override
  String get equipmentKindRegulator => 'Regulator';

  @override
  String get equipmentKindComputer => 'Dive computer';

  @override
  String get equipmentKindTank => 'Tank';

  @override
  String get equipmentKindMask => 'Mask';

  @override
  String get equipmentKindFins => 'Fins';

  @override
  String get equipmentKindLight => 'Light';

  @override
  String get equipmentKindOther => 'Other';

  @override
  String get fieldWeight => 'Weight (kg)';

  @override
  String get fieldWeightImperial => 'Weight (lb)';

  @override
  String weightLastAt(String site, String weight) {
    return 'Last time at $site: $weight';
  }

  @override
  String get weightApply => 'Apply';

  @override
  String get fieldEquipment => 'Equipment';

  @override
  String get equipmentNoneInForm => 'No equipment yet. Add it in your profile.';

  @override
  String get equipmentCreateLink => 'Add equipment';

  @override
  String get detailWeight => 'Weight';

  @override
  String get importedNew => 'New';

  @override
  String get importedNewSemantics => 'Newly imported';

  @override
  String get feedbackBugEntry => 'Report a bug';

  @override
  String get feedbackIdeaEntry => 'Suggest an improvement';

  @override
  String get feedbackBugField => 'What happened?';

  @override
  String get feedbackBugHint =>
      'e.g. When transferring from the EON Core, the app stops after three dives.';

  @override
  String get feedbackBugMissing => 'Please briefly describe what happened.';

  @override
  String get feedbackIdeaField => 'Your idea';

  @override
  String get feedbackIdeaHint =>
      'e.g. I would like to enter the visibility for each dive.';

  @override
  String get feedbackIdeaMissing => 'Please briefly describe your idea.';

  @override
  String get feedbackAttachLog => 'Attach diagnostic log';

  @override
  String get feedbackAttachLogHint =>
      'Contains no places, names or health data.';

  @override
  String get feedbackViewLog => 'View log';

  @override
  String get feedbackPrepare => 'Prepare email';

  @override
  String feedbackPrepareNote(String address) {
    return 'Your email app opens with the message to $address. Nothing is sent until you tap Send there.';
  }

  @override
  String get feedbackNoMailTitle => 'No email app found';

  @override
  String feedbackNoMailBody(String address) {
    return 'Write to $address.';
  }

  @override
  String get feedbackCopyAddress => 'Copy address';

  @override
  String get feedbackAddressCopied => 'Address copied';

  @override
  String get feedbackClose => 'Close';

  @override
  String get healthIntro =>
      'DiveDown reads dives from your Apple Watch in Apple Health: depth, water temperature and heart rate. DiveDown writes nothing to Apple Health.';

  @override
  String get healthDepthLimit =>
      'Apple Health records depths only down to about 40 m.';

  @override
  String get healthDepthLimitImperial =>
      'Apple Health records depths only down to about 130 ft.';

  @override
  String get healthPeriodTitle => 'PERIOD';

  @override
  String healthPeriodSince(String date) {
    return 'Since last import (from $date)';
  }

  @override
  String get healthPeriodYear => 'Last 12 months';

  @override
  String get healthSearch => 'Search for dives';

  @override
  String get healthSearching => 'Searching Apple Health …';

  @override
  String get healthNone => 'No dives found in the chosen period.';

  @override
  String get healthNoneHint =>
      'Dives are recorded by the Apple Watch Ultra with the Depth app or a diving app.';

  @override
  String get healthNoneAccess =>
      'No access? Allow it in the Health app → Profile → Apps → DiveDown.';

  @override
  String get healthNeedsNewerIos => 'Requires iOS 17 or later.';

  @override
  String get healthFailed => 'Apple Health could not be read.';

  @override
  String healthSkippedNoDepth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count workouts without depth skipped.',
      one: '1 workout without depth skipped.',
    );
    return '$_temp0';
  }

  @override
  String get previewSourceHealth => 'From Apple Health';

  @override
  String get chipPulse => 'Heart rate';

  @override
  String get valuePulse => 'Heart rate';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsEmpty => 'No statistics yet. They grow with your dives.';

  @override
  String get statsRecords => 'RECORDS';

  @override
  String get statsDeepest => 'Deepest dive';

  @override
  String get statsLongest => 'Longest dive';

  @override
  String get statsColdest => 'Coldest water';

  @override
  String get statsCountries => 'Countries';

  @override
  String statsDiveRef(String number, String site) {
    return '#$number · $site';
  }

  @override
  String get statsPerYear => 'PER YEAR';

  @override
  String statsYearSpoken(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dives',
      one: '1 dive',
    );
    return '$year: $_temp0';
  }

  @override
  String get statsSites => 'DIVE SITES';

  @override
  String statsTimes(int count) {
    return '$count×';
  }

  @override
  String get statsAir => 'AIR CONSUMPTION';

  @override
  String statsAirLine(String average, String latest) {
    return 'Avg. $average · last $latest';
  }

  @override
  String get statsAirNone =>
      'The trend needs at least two dives with tank pressure and tank size.';

  @override
  String get fieldVisibility => 'Visibility';

  @override
  String get visibilityPoor => 'poor (< 5 m)';

  @override
  String get visibilityPoorImperial => 'poor (< 15 ft)';

  @override
  String get visibilityModerate => 'moderate (5–10 m)';

  @override
  String get visibilityModerateImperial => 'moderate (15–30 ft)';

  @override
  String get visibilityGood => 'good (10–20 m)';

  @override
  String get visibilityGoodImperial => 'good (30–65 ft)';

  @override
  String get visibilityExcellent => 'excellent (> 20 m)';

  @override
  String get visibilityExcellentImperial => 'excellent (> 65 ft)';

  @override
  String get visibilityShortPoor => 'Visibility poor';

  @override
  String get visibilityShortModerate => 'Visibility moderate';

  @override
  String get visibilityShortGood => 'Visibility good';

  @override
  String get visibilityShortExcellent => 'Visibility excellent';

  @override
  String get fieldCurrent => 'Current';

  @override
  String get currentNone => 'none';

  @override
  String get currentLight => 'light';

  @override
  String get currentModerate => 'moderate';

  @override
  String get currentStrong => 'strong';

  @override
  String get currentShortNone => 'no current';

  @override
  String get currentShortLight => 'Current light';

  @override
  String get currentShortModerate => 'Current moderate';

  @override
  String get currentShortStrong => 'Current strong';

  @override
  String get fieldDiveKinds => 'Dive type';

  @override
  String get diveKindReef => 'Reef';

  @override
  String get diveKindWreck => 'Wreck';

  @override
  String get diveKindWall => 'Wall';

  @override
  String get diveKindCave => 'Cave';

  @override
  String get diveKindNight => 'Night';

  @override
  String get diveKindLake => 'Lake';

  @override
  String get diveKindTraining => 'Training';

  @override
  String get diveKindDrift => 'Drift';

  @override
  String get detailConditions => 'CONDITIONS';

  @override
  String conditionsLastAt(String site, String conditions) {
    return 'Last time at $site: $conditions';
  }

  @override
  String visibilityDetail(String level) {
    return 'Visibility $level';
  }

  @override
  String get statsLoadError => 'The statistics could not be loaded.';

  @override
  String get shareDiveTooltip => 'Share dive';

  @override
  String get shareTitle => 'Share dive';

  @override
  String get shareAction => 'Share';

  @override
  String get sharePickPhoto => 'Choose photo';

  @override
  String get shareRemovePhoto => 'Remove photo';

  @override
  String get shareSize => 'Size';

  @override
  String get shareOpacity => 'Opacity';

  @override
  String get sharePosition => 'Position';

  @override
  String get sharePositionTop => 'Top';

  @override
  String get sharePositionMiddle => 'Middle';

  @override
  String get sharePositionBottom => 'Bottom';

  @override
  String shareSizeValue(int percent) {
    return 'Size $percent percent';
  }

  @override
  String shareOpacityValue(int percent) {
    return 'Opacity $percent percent';
  }

  @override
  String get sharePreviewPhoto => 'Preview: dive details on photo';

  @override
  String get sharePreviewPlain =>
      'Preview: dive details on a coloured background';

  @override
  String shareCardSemantics(String position, int percent) {
    return 'Dive details, position $position, size $percent %';
  }

  @override
  String get sharePhotoFailed => 'The photo could not be opened.';

  @override
  String get shareFailed => 'Sharing did not work. Try again.';

  @override
  String shareCardFallbackTitle(int number) {
    return 'Dive #$number';
  }

  @override
  String get shareCardFallbackTitleNoNumber => 'Dive';

  @override
  String get shareCardMax => 'max.';

  @override
  String get shareCardDuration => 'Duration';

  @override
  String get shareCardWater => 'Water';

  @override
  String get shareCardBrand => 'DiveDown';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'Same as device';

  @override
  String get units => 'Units';

  @override
  String get unitsMetric => 'Metric';

  @override
  String get unitsImperial => 'Imperial';

  @override
  String get unitsMetricHint => 'm, bar, °C, kg';

  @override
  String get unitsImperialHint => 'ft, psi, °F, lb';

  @override
  String get formatDate => 'd MMM yyyy';

  @override
  String get formatShortDate => 'd MMM';

  @override
  String get formatSpokenDate => 'd MMMM';

  @override
  String get decimalSeparator => '.';

  @override
  String get gasAir => 'Air';

  @override
  String get feedbackSubjectBug => 'DiveDown: Bug report';

  @override
  String get feedbackSubjectIdea => 'DiveDown: Suggestion';

  @override
  String get backupFilePrefix => 'DiveDown-Backup';

  @override
  String get diagnosticsFilePrefix => 'DiveDown-Diagnostics';

  @override
  String get fieldPartners => 'Dive partners';

  @override
  String get partnerAddField => 'Add a name';

  @override
  String partnerCreateAs(String name, String role) {
    return 'Add ‘$name’ as $role';
  }

  @override
  String partnerRemove(String name, String role) {
    return 'Remove $name, $role';
  }

  @override
  String get partnerRoleBuddy => 'Buddy';

  @override
  String get partnerRoleGuide => 'Guide';

  @override
  String get sectionPartners => 'DIVE PARTNERS';

  @override
  String get partnersEmpty => 'No dive partners yet. You add them on a dive.';

  @override
  String get partnerEditTitle => 'Edit dive partner';

  @override
  String get partnerNameField => 'Name';

  @override
  String get partnerNameMissing => 'Please enter a name.';

  @override
  String get partnerNameTaken => 'This dive partner already exists.';

  @override
  String partnerDeleteQuestion(String name) {
    return 'Delete $name? The name stays on earlier dives.';
  }

  @override
  String partnerWithRole(String name, String role) {
    return '$name · $role';
  }

  @override
  String get sectionCertifications => 'CERTIFICATIONS';

  @override
  String get certificationsEmpty => 'No certifications added yet.';

  @override
  String get certificationAdd => 'Add certification';

  @override
  String get certificationNewTitle => 'New certification';

  @override
  String get certificationEditTitle => 'Edit certification';

  @override
  String get certificationOrgField => 'Organisation (e.g. PADI, SSI, CMAS)';

  @override
  String get certificationNameField => 'Level / name (e.g. AOWD)';

  @override
  String get certificationNumberField => 'Number (optional)';

  @override
  String get certificationDateField => 'Issued on (optional)';

  @override
  String get certificationDatePick => 'Choose date';

  @override
  String get certificationDateClear => 'Clear date';

  @override
  String get certificationNotesField => 'Notes (optional)';

  @override
  String get certificationOrgMissing => 'Please enter an organisation.';

  @override
  String get certificationNameMissing => 'Please enter a level or name.';

  @override
  String certificationDeleteQuestion(String name) {
    return 'Delete certification ‘$name’?';
  }

  @override
  String get certificationCardField => 'Card image (optional)';

  @override
  String get certificationCardHint =>
      'Store a photo or shared card image (e.g. from the PADI app) offline. Location and camera data are stripped.';

  @override
  String get certificationCardPick => 'Choose card image';

  @override
  String get certificationCardChange => 'Change image';

  @override
  String get certificationCardRemove => 'Remove image';

  @override
  String get certificationCardShow => 'Show card full screen';

  @override
  String get certificationCardTooLarge => 'This image is too large.';

  @override
  String get certificationCardUnreadable => 'This image could not be read.';

  @override
  String get certificationCardZoomHint => 'Pinch to zoom';

  @override
  String get detailSurfaceInterval => 'Surface interval';

  @override
  String get detailPreviousDive => 'Previous dive';

  @override
  String get detailNextDive => 'Next dive';

  @override
  String get detailOpenMap => 'Open on map';

  @override
  String get statsWorldMap => 'DIVE LOCATIONS';

  @override
  String statsMapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sites on the map',
      one: '1 site on the map',
    );
    return '$_temp0';
  }

  @override
  String get logbookSearchAction => 'Search dives';

  @override
  String get logbookSearchHint => 'Site, notes, partner …';

  @override
  String get logbookSearchClear => 'Clear search';

  @override
  String get logbookFilterAllYears => 'All years';

  @override
  String get logbookFilterRatingHigh => '4+ ★';

  @override
  String get logbookFilterEmpty => 'No dives match your search.';

  @override
  String get logbookFilterReset => 'Reset filters';

  @override
  String logbookFilterCount(int shown, int total) {
    return '$shown of $total';
  }

  @override
  String get exportEntry => 'Export logbook';

  @override
  String get exportSheetTitle => 'Export logbook';

  @override
  String get exportCsvTitle => 'CSV spreadsheet';

  @override
  String get exportCsvSubtitle => 'For Excel, Numbers and spreadsheets';

  @override
  String get exportUddfTitle => 'UDDF dive file';

  @override
  String get exportUddfSubtitle =>
      'Open standard incl. depth profiles for other dive apps';

  @override
  String get exportEmpty => 'No dives to export yet.';

  @override
  String get exportFailed => 'Export failed. Please try again.';

  @override
  String get exportFilePrefix => 'DiveDown-Export';

  @override
  String get previewSetPartners => 'Partners for selected';

  @override
  String get previewSetEquipment => 'Equipment for selected';

  @override
  String previewPartnersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Partners for $count dives',
      one: 'Partners for 1 dive',
    );
    return '$_temp0';
  }

  @override
  String previewEquipmentTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Equipment for $count dives',
      one: 'Equipment for 1 dive',
    );
    return '$_temp0';
  }

  @override
  String get previewUseDefaultEquipment => 'Select default equipment';

  @override
  String get previewApply => 'Apply';

  @override
  String get previewClearSelection => 'Clear selection';

  @override
  String previewEquipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pieces of equipment',
      one: '1 piece of equipment',
    );
    return '$_temp0';
  }
}
