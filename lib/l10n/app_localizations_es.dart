// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'DiveDown';

  @override
  String get navLogbook => 'Bitácora';

  @override
  String get navImport => 'Importar';

  @override
  String get navProfile => 'Perfil';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get retry => 'Reintentar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get delete => 'Eliminar';

  @override
  String get undo => 'Deshacer';

  @override
  String get save => 'Guardar';

  @override
  String get valueMissing => '—';

  @override
  String get startupError => 'No se pudo abrir la bitácora.';

  @override
  String get settingsLicences => 'Licencias de código abierto';

  @override
  String get settingsSectionDiver => 'BUCEADOR';

  @override
  String get settingsSectionDevices => 'DISPOSITIVOS';

  @override
  String get settingsSectionAppearance => 'ASPECTO';

  @override
  String get settingsSectionAbout => 'ACERCA DE DIVEDOWN';

  @override
  String get settingsSectionData => 'DATOS';

  @override
  String get settingsSectionHelp => 'AYUDA';

  @override
  String get diagnosticsTitle => 'Compartir registros de diagnóstico';

  @override
  String get diagnosticsInfo =>
      'Ayuda a encontrar errores: envía el registro al desarrollador. No contiene lugares, nombres ni datos de salud.';

  @override
  String get diagnosticsEmpty => 'Todavía no hay entradas en el registro.';

  @override
  String diagnosticsMore(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '… $countString líneas más',
      one: '… 1 línea más',
    );
    return '$_temp0';
  }

  @override
  String get diagnosticsShare => 'Compartir';

  @override
  String get diagnosticsHint => 'Mejor por correo.';

  @override
  String get diagnosticsFailed => 'No se pudo compartir el registro.';

  @override
  String get sendLogs => 'Enviar registros al desarrollador';

  @override
  String get backupEntry => 'Guardar copia de la bitácora';

  @override
  String get restoreEntry => 'Restaurar bitácora';

  @override
  String get backupInfo =>
      'Crea un archivo con todas tus inmersiones. Guárdalo, por ejemplo, en «Archivos» o envíatelo por correo.';

  @override
  String get backupWarning =>
      'El archivo no está cifrado y contiene datos de salud (pulso).';

  @override
  String get backupCreate => 'Crear copia de seguridad';

  @override
  String get backupCreated => 'Copia de seguridad creada';

  @override
  String get backupFailed => 'No se pudo crear la copia de seguridad.';

  @override
  String restoreSummary(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Copia del $date · $count inmersiones',
      one: 'Copia del $date · 1 inmersión',
    );
    return '$_temp0';
  }

  @override
  String get restoreReplaceInfo =>
      'Tu bitácora actual se sustituirá. Antes se crea una copia automáticamente.';

  @override
  String get restoreAction => 'Restaurar';

  @override
  String get restoreRunning => 'Restaurando la bitácora …';

  @override
  String get restoreDone => 'Restaurada';

  @override
  String get restoreInvalid =>
      'Este archivo no es una copia de seguridad válida de DiveDown.';

  @override
  String get restoreCorrupt =>
      'La copia de seguridad está dañada y no se puede usar.';

  @override
  String get restoreNewer =>
      'Esta copia de seguridad es de una versión más reciente de DiveDown. Actualiza primero la app.';

  @override
  String get restoreTooLarge =>
      'El archivo es demasiado grande para una copia de seguridad de DiveDown.';

  @override
  String get restoreFailed =>
      'No se pudo restaurar. Tu bitácora no ha cambiado.';

  @override
  String get restoreFailedDamaged =>
      'No se pudo restaurar. No se pudo recuperar tu bitácora anterior. Queda una copia en este dispositivo. No elimines la app y ponte en contacto con el desarrollador.';

  @override
  String get restoreFailedNoCopy =>
      'No se pudo restaurar. No se puede leer tu bitácora anterior. No elimines la app y ponte en contacto con el desarrollador.';

  @override
  String get saveFailed =>
      'No se pudo guardar. Tus datos siguen aquí. Inténtalo de nuevo.';

  @override
  String get changeFailed => 'Cambio no guardado. Inténtalo de nuevo.';

  @override
  String get undoFailed => 'La inmersión sigue eliminada. Inténtalo de nuevo.';

  @override
  String get deleteFailed =>
      'No se pudo eliminar. La inmersión sigue aquí. Inténtalo de nuevo.';

  @override
  String get storageFull =>
      'No hay suficiente espacio. Libera espacio e inténtalo de nuevo.';

  @override
  String get reminderNever => 'Todavía no hay copia de seguridad.';

  @override
  String reminderLast(int days) {
    return 'Última copia hace $days días.';
  }

  @override
  String get reminderAction => 'Guardar copia ahora';

  @override
  String get reminderDismiss => 'Ocultar recordatorio';

  @override
  String get settingsName => 'Nombre';

  @override
  String get settingsRenameTitle => 'Cambiar nombre';

  @override
  String get settingsStartNumber => 'La numeración empieza en';

  @override
  String get settingsStartNumberHint =>
      'Para inmersiones de bitácoras anteriores';

  @override
  String get settingsStartNumberInvalid => 'Introduce un número del 1 al 9999.';

  @override
  String get settingsShiftTitle => '¿Desplazar números?';

  @override
  String settingsShiftBody(int from, int to, int newFrom, int newTo) {
    return '#$from–#$to pasan a ser #$newFrom–#$newTo.';
  }

  @override
  String get settingsShift => 'Desplazar';

  @override
  String get settingsNoDevices =>
      'Todavía no hay ningún ordenador de buceo conectado.';

  @override
  String get settingsConnectDevice => 'Conectar ordenador de buceo';

  @override
  String settingsLastDive(String date) {
    return 'Última: $date';
  }

  @override
  String get settingsNoDivesYet => 'Todavía no hay inmersiones';

  @override
  String settingsForgetTooltip(String name) {
    return 'Olvidar $name';
  }

  @override
  String settingsForgetTitle(String name) {
    return '¿Olvidar $name?';
  }

  @override
  String get settingsForgetBody =>
      'En la próxima transferencia se volverán a leer todas las inmersiones; los duplicados se detectan.';

  @override
  String get settingsForget => 'Olvidar';

  @override
  String get settingsThemeSystem => 'Sistema';

  @override
  String get settingsThemeLight => 'Claro';

  @override
  String get settingsThemeDark => 'Oscuro';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String settingsLibdc(String version) {
    return 'libdivecomputer $version';
  }

  @override
  String get settingsLicence => 'Licencia: GPL-3.0-or-later';

  @override
  String get settingsPrivacy => 'Política de privacidad';

  @override
  String get settingsSource => 'Código fuente';

  @override
  String siteUseNew(String name) {
    return 'Usar «$name» como nuevo punto de inmersión';
  }

  @override
  String get welcomeTitle => 'Te damos la bienvenida a DiveDown';

  @override
  String get welcomeBody =>
      '¿Quién bucea? Puedes cambiar el nombre más tarde en los ajustes.';

  @override
  String get welcomeName => 'Nombre';

  @override
  String get welcomeNameMissing => 'Introduce un nombre.';

  @override
  String get welcomeStart => 'Empezar';

  @override
  String get welcomeLocalOnly =>
      'Todos los datos se quedan en este dispositivo.';

  @override
  String get tourEntry => 'Ver el recorrido';

  @override
  String get tourBack => 'Atrás';

  @override
  String get tourNext => 'Siguiente';

  @override
  String get tourDone => 'Listo';

  @override
  String get tourSkip => 'Omitir';

  @override
  String get tourClose => 'Cerrar';

  @override
  String tourPage(int page, int count) {
    return '$page de $count';
  }

  @override
  String tourPageSpoken(int page, int count) {
    return 'Página $page de $count';
  }

  @override
  String get tourAddTitle => 'Añadir inmersiones';

  @override
  String get tourAddManual => 'A mano';

  @override
  String get tourAddManualText =>
      'En la bitácora, toca el signo más arriba a la derecha y luego «Añadir a mano».';

  @override
  String get tourAddComputer => 'Ordenador de buceo';

  @override
  String get tourAddComputerText =>
      'En la bitácora, toca el signo más arriba a la derecha y transfiere tus inmersiones por Bluetooth.';

  @override
  String get tourAddFit => 'Archivo FIT';

  @override
  String get tourAddFitText =>
      'Importa archivos de la app de Suunto o de Garmin.';

  @override
  String get tourAddHealth => 'Apple Health';

  @override
  String get tourAddHealthText =>
      'Importa inmersiones de tu Apple Watch. Requiere iOS 17 o posterior.';

  @override
  String get tourLogbookTitle => 'Bitácora y estadísticas';

  @override
  String get tourLogbookList => 'Bitácora';

  @override
  String get tourLogbookListText =>
      'Aquí están todas tus inmersiones, la más reciente arriba. Toca una inmersión para ver todos los datos y pasar a la anterior o la siguiente.';

  @override
  String get tourLogbookSearch => 'Búsqueda y filtros';

  @override
  String get tourLogbookSearchText =>
      'Busca por punto de inmersión, notas o compañero y filtra por año, tipo de inmersión o valoración.';

  @override
  String get tourLogbookStats => 'Estadísticas y mapa mundial';

  @override
  String get tourLogbookStatsText =>
      'En «Estadísticas» ves tu mapa mundial sin conexión, récords, años y puntos de inmersión.';

  @override
  String get tourProfileTitle => 'Tu perfil de inmersión';

  @override
  String get tourProfileIntro =>
      'En las inmersiones con mediciones registradas puedes ver más:';

  @override
  String get tourProfileValues => 'Valores';

  @override
  String get tourProfileValuesText =>
      'Toca la curva para ver la profundidad y otros valores en ese momento.';

  @override
  String get tourProfileLayers => 'Capas';

  @override
  String get tourProfileLayersText =>
      'Muestra temperatura, presión de la botella, consumo de aire o pulso si hay esos valores.';

  @override
  String get tourProfileFullscreen => 'Pantalla completa';

  @override
  String get tourProfileFullscreenText =>
      'Toca «Pantalla completa». Con dos dedos amplías la curva.';

  @override
  String get tourProfileNote => 'Todos los valores son solo informativos.';

  @override
  String get tourShareTitle => 'Compartir una inmersión';

  @override
  String get tourShareImage => 'Crear una imagen';

  @override
  String get tourShareImageText =>
      'Abre una inmersión y toca arriba el icono de compartir.';

  @override
  String get tourSharePhoto => 'Tu propia foto';

  @override
  String get tourSharePhotoText =>
      'Elige una foto de fondo y mueve la tarjeta con los datos de la inmersión al sitio adecuado.';

  @override
  String get tourShareSend => 'Compartir';

  @override
  String get tourShareSendText => 'Tú decides con qué app envías la imagen.';

  @override
  String get tourGearTitle => 'Perfil, equipo y títulos';

  @override
  String get tourGearAdd => 'Equipo';

  @override
  String get tourGearAddText => 'Añade tu equipo en «Perfil».';

  @override
  String get tourGearDefault => 'Predeterminado';

  @override
  String get tourGearDefaultText =>
      'Las piezas marcadas como «Predeterminado» se añaden automáticamente a las inmersiones nuevas.';

  @override
  String get tourGearWeight => 'Lastre';

  @override
  String get tourGearWeightText =>
      'Anota tu lastre en cada inmersión. La próxima vez en el mismo sitio verás cuánto llevabas.';

  @override
  String get tourGearPartners => 'Compañeros de buceo';

  @override
  String get tourGearPartnersText =>
      'Anota en la inmersión quién te acompañó. Ahí mismo añades a personas nuevas como compañero o guía.';

  @override
  String get tourGearCerts => 'Titulaciones';

  @override
  String get tourGearCertsText =>
      'Guarda tus titulaciones con imagen de la tarjeta (p. ej. de la app de PADI) y número sin conexión en «Perfil», en TITULACIONES.';

  @override
  String get tourSafeTitle => 'Copias, exportación y ayuda';

  @override
  String get tourSafeBackup => 'Copia de seguridad';

  @override
  String get tourSafeBackupText =>
      'Tus datos solo están en este dispositivo. En los ajustes (engranaje en «Perfil»), toca con regularidad «Guardar copia de la bitácora».';

  @override
  String get tourSafeRestore => 'Restaurar';

  @override
  String get tourSafeRestoreText =>
      'Con «Restaurar bitácora» recuperas una copia, también en un móvil nuevo.';

  @override
  String get tourSafeExport => 'Exportar';

  @override
  String get tourSafeExportText =>
      'Con «Exportar diario» compartes tu bitácora como tabla CSV o en el formato abierto UDDF con perfiles de profundidad.';

  @override
  String get tourSafeHelp => 'Ayuda';

  @override
  String get tourSafeHelpText =>
      'En los ajustes, en AYUDA, puedes informar de un error, sugerir una mejora o volver a ver este recorrido.';

  @override
  String get logbookEmptyTitle => 'Todavía no hay inmersiones';

  @override
  String get logbookEmptyBody =>
      'Importa desde el ordenador de buceo o añade una inmersión a mano.';

  @override
  String get logbookManualEntry => 'Añadir a mano';

  @override
  String get addDive => 'Añadir inmersión';

  @override
  String get logbookLoadError => 'No se pudo cargar la bitácora.';

  @override
  String get noSite => 'Sin punto de inmersión';

  @override
  String logbookTileDives(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'inmersiones',
      one: 'inmersión',
    );
    return '$_temp0';
  }

  @override
  String get logbookTileUnderwater => 'bajo el agua';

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

    return 'Inmersión $numberString';
  }

  @override
  String depthSpoken(String depth) {
    return '$depth metros';
  }

  @override
  String feetSpoken(int feet) {
    String _temp0 = intl.Intl.pluralLogic(
      feet,
      locale: localeName,
      other: '$feet pies',
      one: '1 pie',
    );
    return '$_temp0';
  }

  @override
  String durationSpoken(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: '$minutes minutos',
      one: '1 minuto',
    );
    return '$_temp0';
  }

  @override
  String get sourceDiveComputer => 'Ordenador de buceo';

  @override
  String get sourceFit => 'Archivo';

  @override
  String get sourceAppleHealth => 'Apple Watch';

  @override
  String get sourceManual => 'A mano';

  @override
  String get sourceSpokenDiveComputer => 'del ordenador de buceo';

  @override
  String get sourceSpokenFit => 'de un archivo';

  @override
  String get sourceSpokenAppleHealth => 'del Apple Watch';

  @override
  String get sourceSpokenManual => 'añadida a mano';

  @override
  String get diveDeleted => 'Inmersión eliminada.';

  @override
  String get detailEdit => 'Editar';

  @override
  String get detailAddSite => 'Añadir punto de inmersión';

  @override
  String get detailNotFound => 'Esta inmersión ya no existe.';

  @override
  String get detailLoadError => 'No se pudo cargar la inmersión.';

  @override
  String get diagnosticsReadError => 'No se pudo leer el registro.';

  @override
  String get metricMaxDepth => 'Prof. máx.';

  @override
  String get metricDuration => 'Duración';

  @override
  String get metricAvgDepth => 'Prof. media';

  @override
  String get metricMinTemperature => 'Temp. agua mín.';

  @override
  String get metricPressure => 'Presión';

  @override
  String get metricSac => 'SAC medio';

  @override
  String get metricGas => 'Gas';

  @override
  String get metricWaterType => 'Tipo de agua';

  @override
  String get waterSalt => 'Agua salada';

  @override
  String get waterFresh => 'Agua dulce';

  @override
  String get sacNeedsPressure =>
      'Para el consumo de aire hacen falta la presión y el tamaño de la botella.';

  @override
  String get sacAddTankSize => 'Añadir tamaño de la botella';

  @override
  String get estimatedProfile => 'Perfil estimado';

  @override
  String profileSemantics(String depth, String time, String duration) {
    return 'Perfil de profundidad: máx. $depth a los $time, duración $duration';
  }

  @override
  String get metricWater => 'Agua';

  @override
  String get metricTank => 'Botella';

  @override
  String get sacMeasured => 'medido';

  @override
  String sacEstimatedFrom(String pressure) {
    return 'estimado a partir de $pressure';
  }

  @override
  String get chipTemperature => 'Temperatura';

  @override
  String get chipAir => 'Presión de la botella';

  @override
  String get chipAirEstimated => 'Presión de la botella (estimada)';

  @override
  String get chipSac => 'Consumo de aire';

  @override
  String get chipLayersSpoken => 'Capas del gráfico';

  @override
  String profileAxesLimit(String name) {
    return 'Como mucho dos valores con eje propio. «$name» está ahora desactivado.';
  }

  @override
  String get valueTime => 'Tiempo';

  @override
  String get valueDepth => 'Profundidad';

  @override
  String get valueTemperature => 'Temperatura';

  @override
  String get valueNdl => 'NDL';

  @override
  String get valueAmbient => 'Ambiente';

  @override
  String get valueAirNow => 'Aire ahora';

  @override
  String get valueTankLeft => 'Queda en la botella';

  @override
  String get valueUsed => 'Consumido hasta ahora';

  @override
  String valueAbout(String value) {
    return 'aprox. $value';
  }

  @override
  String airEstimateNote(String pressure, String volume) {
    return 'Valores de aire estimados a partir de la presión inicial y final ($pressure, $volume)';
  }

  @override
  String get airEnterPressure => 'Añadir presión inicial y final';

  @override
  String get profileDisclaimer =>
      'Valores del ordenador de buceo, solo informativos.';

  @override
  String get profileDisclaimerEstimated =>
      'Valores del ordenador de buceo, solo informativos. El aire es estimado porque no se registró la presión de la botella.';

  @override
  String get profileShowTable => 'Mostrar como tabla';

  @override
  String get profileFullscreen => 'Pantalla completa';

  @override
  String get profileFullscreenClose => 'Cerrar';

  @override
  String profileRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get profileTableTitle => 'Valores por minuto';

  @override
  String get tanksTitle => 'Botellas';

  @override
  String tankNumber(int number) {
    return 'Botella $number';
  }

  @override
  String get eventsTitle => 'Eventos';

  @override
  String eventWarningSpoken(String event) {
    return 'Aviso: $event';
  }

  @override
  String get equipmentDeletedSuffix => '(eliminado)';

  @override
  String get eventGasChange => 'Cambio de gas';

  @override
  String get eventAscent => 'Ascenso demasiado rápido';

  @override
  String get eventSafetyStop => 'Parada de seguridad';

  @override
  String get eventDeco => 'Parada de descompresión';

  @override
  String get eventDeepStop => 'Parada profunda';

  @override
  String get eventCeiling => 'Techo de descompresión superado';

  @override
  String get eventViolation => 'Límite superado';

  @override
  String get eventBookmark => 'Marca';

  @override
  String get eventSurface => 'En superficie';

  @override
  String get eventRbt => 'Tiempo de fondo restante';

  @override
  String get eventAirTime => 'Tiempo de aire';

  @override
  String get eventMaxDepth => 'Profundidad máxima';

  @override
  String get eventDiveTime => 'Tiempo de inmersión';

  @override
  String get eventWorkload => 'Esfuerzo respiratorio alto';

  @override
  String get eventTransmitter => 'Aviso del transmisor';

  @override
  String get eventTissueLevel => 'Saturación de tejidos';

  @override
  String get eventHeading => 'Rumbo de la brújula';

  @override
  String get eventFloor => 'Límite de profundidad';

  @override
  String get eventOlf => 'Exposición al oxígeno';

  @override
  String get eventPo2 => 'Presión parcial de oxígeno';

  @override
  String get eventRgbm => 'Aviso RGBM';

  @override
  String eventUnknown(String code) {
    return 'Evento ($code)';
  }

  @override
  String get notesTitle => 'Notas';

  @override
  String ratingSpoken(int stars) {
    return 'Valoración: $stars de 5 estrellas';
  }

  @override
  String get deleteDialogTitle => '¿Eliminar inmersión?';

  @override
  String get formNewTitle => 'Añadir inmersión';

  @override
  String get formEditTitle => 'Editar inmersión';

  @override
  String get fieldSite => 'Punto de inmersión';

  @override
  String get fieldDate => 'Fecha';

  @override
  String get fieldStartTime => 'Hora de inicio';

  @override
  String get fieldDuration => 'Duración (min)';

  @override
  String get fieldMaxDepth => 'Prof. máx. (m)';

  @override
  String get fieldMaxDepthImperial => 'Prof. máx. (ft)';

  @override
  String get fieldAvgDepth => 'Prof. media (m)';

  @override
  String get fieldAvgDepthImperial => 'Prof. media (ft)';

  @override
  String get fieldTemperature => 'Temp. agua (°C)';

  @override
  String get fieldTemperatureImperial => 'Temp. agua (°F)';

  @override
  String get fieldTankVolume => 'Botella (l)';

  @override
  String get fieldTankVolumeImperial => 'Botella (cuft)';

  @override
  String get fieldWorkingPressure => 'Presión de trabajo (psi)';

  @override
  String get fieldStartPressure => 'Presión inicial (bar)';

  @override
  String get fieldStartPressureImperial => 'Presión inicial (psi)';

  @override
  String get fieldEndPressure => 'Presión final (bar)';

  @override
  String get fieldEndPressureImperial => 'Presión final (psi)';

  @override
  String get fieldO2 => 'O₂ (%)';

  @override
  String get fieldWaterType => 'Tipo de agua';

  @override
  String get fieldNotes => 'Notas';

  @override
  String get fieldRating => 'Valoración';

  @override
  String ratingStars(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count estrellas',
      one: '1 estrella',
    );
    return '$_temp0';
  }

  @override
  String requiredField(String label) {
    return '$label *';
  }

  @override
  String get discardTitle => '¿Descartar cambios?';

  @override
  String get discard => 'Descartar';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get errorRequired => 'Rellena este campo.';

  @override
  String get errorNotANumber => 'Introduce un número.';

  @override
  String get errorDateInFuture => 'La fecha no puede estar en el futuro.';

  @override
  String get errorDuration => 'La duración debe estar entre 1 y 1440 min.';

  @override
  String get errorDepth => 'La profundidad debe estar entre 0 y 350 m.';

  @override
  String get errorDepthImperial =>
      'La profundidad debe estar entre 0 y 1.148 ft.';

  @override
  String get errorAvgDepthAboveMax =>
      'La profundidad media no puede ser mayor que la máxima.';

  @override
  String get errorTemperature => 'La temperatura debe estar entre −5 y 45 °C.';

  @override
  String get errorTemperatureImperial =>
      'La temperatura debe estar entre 23 y 113 °F.';

  @override
  String get errorVolume =>
      'El tamaño de la botella debe estar entre 0 y 30 l.';

  @override
  String get errorVolumeImperial =>
      'El tamaño de la botella y la presión de trabajo no encajan.';

  @override
  String get errorVolumeNotPositive =>
      'El tamaño de la botella debe ser mayor que 0.';

  @override
  String get errorWorkingPressure =>
      'La presión de trabajo debe estar entre 1 y 5.801 psi.';

  @override
  String get errorPressure => 'La presión debe estar entre 0 y 400 bar.';

  @override
  String get errorPressureImperial =>
      'La presión debe estar entre 0 y 5.801 psi.';

  @override
  String get errorEndPressure =>
      'La presión final debe ser menor que la inicial.';

  @override
  String get errorO2 => 'La proporción de O₂ debe estar entre 1 y 100 %.';

  @override
  String get errorWeight => 'El lastre debe estar entre 0 y 40 kg.';

  @override
  String get errorWeightImperial => 'El lastre debe estar entre 0 y 88 lb.';

  @override
  String get importSourceComputer => 'Ordenador de buceo';

  @override
  String get importSourceComputerHint => 'Transferir por Bluetooth';

  @override
  String get importSourceFit => 'Archivo FIT';

  @override
  String get importSourceFitHint => 'Archivo de la app de Suunto o de Garmin';

  @override
  String get importSourceHealth => 'Apple Health';

  @override
  String get importSourceHealthHint => 'Inmersiones del Apple Watch';

  @override
  String get importComingSoon =>
      'Llegará en una de las próximas actualizaciones.';

  @override
  String get btOff => 'El Bluetooth está desactivado.';

  @override
  String get btTurnOn => 'Activar Bluetooth';

  @override
  String get btTurnOnIos => 'Activa el Bluetooth en el centro de control.';

  @override
  String get btExplain =>
      'DiveDown necesita Bluetooth para cargar inmersiones de tu ordenador de buceo. No se guardan otros dispositivos.';

  @override
  String get btContinue => 'Continuar';

  @override
  String get btDenied =>
      'Sin permiso de Bluetooth, DiveDown no puede encontrar ordenadores de buceo.';

  @override
  String get btOpenSettings => 'Abrir ajustes';

  @override
  String get scanPairHintEonCore =>
      'Activa el Bluetooth en el ordenador de buceo: EON Core → Ajustes → Conectividad → Emparejar.';

  @override
  String get scanHintSuuntoWatch =>
      'Suunto Ocean y Nautic (experimental): Cierra del todo la app de Suunto y mueve un poco el reloj.';

  @override
  String get scanRunning => 'Buscando ordenadores de buceo …';

  @override
  String get scanStop => 'Detener';

  @override
  String get scanAgain => 'Buscar de nuevo';

  @override
  String get scanNothing => 'No se encontró ningún ordenador de buceo.';

  @override
  String get scanCheckBluetooth =>
      '¿Está activado el Bluetooth en el ordenador de buceo?';

  @override
  String get scanCheckDistance =>
      '¿Está el ordenador de buceo cerca del móvil?';

  @override
  String get scanCheckSuuntoApp =>
      'Cierra del todo la app de Suunto. Si no, mantiene la conexión con el EON Core, incluso en segundo plano.';

  @override
  String get scanCheckSuuntoWatch =>
      'Suunto Ocean o Nautic: ¿Está el reloj conectado a otro móvil? Desactiva allí el Bluetooth.';

  @override
  String get scanKnown => 'Conocido';

  @override
  String get scanExperimental =>
      'Experimental: Revisa las inmersiones después de la transferencia.';

  @override
  String get scanUnsupported => 'Este modelo no es compatible directamente.';

  @override
  String get scanUseFit => 'Usa la importación por archivo FIT.';

  @override
  String get scanFitGuide => 'Ir a la guía FIT';

  @override
  String get fitGuideTitle => 'Cómo exportar desde la app de Suunto';

  @override
  String get fitGuideSteps =>
      '1. Abre la app de Suunto y elige la inmersión.\n2. Toca ⋯ → «Exportar» o «Compartir» y elige FIT.\n3. Elige DiveDown o guarda el archivo y ábrelo aquí.';

  @override
  String get ok => 'Aceptar';

  @override
  String transferConnecting(String name) {
    return 'Conectando con $name …';
  }

  @override
  String transferFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inmersiones nuevas encontradas …',
      one: '1 inmersión nueva encontrada …',
    );
    return '$_temp0';
  }

  @override
  String get transferKeepClose =>
      'Mantén el ordenador de buceo cerca. Puede tardar unos minutos.';

  @override
  String get transferWatchDuration =>
      'Deja el reloj junto al móvil y DiveDown abierto. Con muchas inmersiones puede tardar más de 30 minutos.';

  @override
  String get transferWatchCode =>
      'Si el móvil pide un código, introduce el que muestra el reloj. Mientras tanto, no abras la app de Suunto.';

  @override
  String get transferUpToDate =>
      'Todo al día. No hay inmersiones nuevas en el ordenador de buceo.';

  @override
  String get transferDone => 'Listo';

  @override
  String get transferLost => 'Se ha perdido la conexión.';

  @override
  String get transferPairingFailed =>
      'No se ha podido emparejar el ordenador de buceo.';

  @override
  String get transferPairingHint =>
      'Conecta de nuevo e introduce el código que muestra el ordenador de buceo. Si vuelve a fallar, elimínalo en los ajustes de Bluetooth del móvil e inténtalo otra vez. Es posible que después tengas que emparejar también un reloj Suunto de nuevo en la app de Suunto.';

  @override
  String transferPartial(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se transfirieron $count inmersiones.',
      one: 'Se transfirió 1 inmersión.',
    );
    return '$_temp0';
  }

  @override
  String get transferCheckReceived => 'Revisar las transferidas';

  @override
  String get transferReconnect => 'Volver a conectar';

  @override
  String get transferCancelled => 'Transferencia cancelada.';

  @override
  String get transferFailed => 'La transferencia ha fallado.';

  @override
  String errorCode(String code) {
    return 'Código de error: $code';
  }

  @override
  String get pinTitle => 'Introducir código';

  @override
  String pinBody(String name, String id) {
    return '$name (••$id) pide un código. Introduce el código que aparece en el ordenador de buceo.';
  }

  @override
  String get pinField => 'Código';

  @override
  String get pinConfirm => 'Confirmar';

  @override
  String get pinTimeout => 'Se acabó el tiempo. Vuelve a conectar.';

  @override
  String get serialTitle => 'Otro número de serie';

  @override
  String serialBody(String product) {
    return 'Este dispositivo indica un número de serie distinto al de tu «$product» guardado. Si no conoces el dispositivo, cancela.';
  }

  @override
  String get serialUseAsNew => 'Usar como dispositivo nuevo';

  @override
  String previewSourceComputer(String name) {
    return 'Del ordenador de buceo: $name';
  }

  @override
  String previewSimilar(String date, String depth, String duration) {
    return 'Ya hay una inmersión parecida ($date, $depth, $duration)';
  }

  @override
  String get previewSimilarInList => 'Inmersión parecida en esta lista';

  @override
  String get previewSimilarPlain => 'Ya hay una inmersión parecida';

  @override
  String get previewSameIdOtherData =>
      'Mismo identificador, pero datos distintos';

  @override
  String previewValuesRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se quitaron mediciones no plausibles de $count inmersiones.',
      one: 'Se quitaron mediciones no plausibles de 1 inmersión.',
    );
    return '$_temp0';
  }

  @override
  String get previewAlreadyThere => 'Ya está en la bitácora';

  @override
  String get previewRejected => 'Valores no plausibles, no se puede importar.';

  @override
  String previewImport(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Importar $count inmersiones',
      one: 'Importar 1 inmersión',
    );
    return '$_temp0';
  }

  @override
  String get previewNothing => 'Nada seleccionado';

  @override
  String lastUsed(String product, String when) {
    return 'Último: $product, $when';
  }

  @override
  String get lastUsedToday => 'hoy';

  @override
  String get lastUsedYesterday => 'ayer';

  @override
  String lastUsedDaysAgo(int days) {
    return 'hace $days días';
  }

  @override
  String get previewSetSite => 'Poner punto de inmersión a las seleccionadas';

  @override
  String previewSiteTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Punto de inmersión para $count inmersiones',
      one: 'Punto de inmersión para 1 inmersión',
    );
    return '$_temp0';
  }

  @override
  String get previewSiteApply => 'Aplicar';

  @override
  String get previewSiteRemove => 'Quitar punto de inmersión';

  @override
  String get previewCompare => 'Comparar';

  @override
  String get compareTitle => 'Comparar inmersiones';

  @override
  String compareRowSpoken(String label, String fresh, String stored) {
    return '$label: nueva $fresh, en la bitácora $stored';
  }

  @override
  String compareRowDiffers(String row) {
    return '$row, distinto';
  }

  @override
  String get compareValueMissing => 'sin dato';

  @override
  String compareChartSpoken(
    String freshDepth,
    String freshDuration,
    String storedDepth,
    String storedDuration,
  ) {
    return 'Perfiles comparados. Nueva: máx. $freshDepth, duración $freshDuration. En la bitácora: máx. $storedDepth, duración $storedDuration.';
  }

  @override
  String get compareNew => 'Nueva';

  @override
  String get compareStored => 'En la bitácora';

  @override
  String get compareSource => 'Origen';

  @override
  String get compareImport => 'Importar';

  @override
  String get compareSkip => 'No importar';

  @override
  String importedSnack(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inmersiones importadas',
      one: '1 inmersión importada',
    );
    return '$_temp0';
  }

  @override
  String importNotSaved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count no se pudieron',
      one: '1 no se pudo',
    );
    return '$_temp0 guardar.';
  }

  @override
  String get fitReading => 'Leyendo el archivo …';

  @override
  String get fitTooLarge => 'El archivo es demasiado grande (máx. 10 MB).';

  @override
  String get fitUnreadable =>
      'No se pudo leer este archivo. ¿Es un archivo FIT de la app de Suunto o de Garmin?';

  @override
  String get fitNoDive =>
      'El archivo no contiene ninguna inmersión (sino, por ejemplo, carrera o ciclismo).';

  @override
  String get fitTimeout =>
      'La lectura ha tardado demasiado. Puede que el archivo esté dañado.';

  @override
  String previewSourceFile(String name) {
    return 'Del archivo: $name';
  }

  @override
  String get settingsSectionEquipment => 'EQUIPO';

  @override
  String get equipmentEmpty =>
      'Todavía no hay equipo. Las piezas predeterminadas se añaden automáticamente a las inmersiones nuevas.';

  @override
  String get equipmentAdd => 'Añadir equipo';

  @override
  String get equipmentEditTitle => 'Editar equipo';

  @override
  String get equipmentKindField => 'Tipo';

  @override
  String get equipmentNameField => 'Nombre';

  @override
  String get equipmentNameHint => 'Scubapro Hydros Pro';

  @override
  String get equipmentNotesField => 'Nota';

  @override
  String get equipmentDefault => 'Predeterminado';

  @override
  String get equipmentDefaultHint =>
      'Las inmersiones nuevas llevan esta pieza automáticamente.';

  @override
  String get equipmentNameMissing => 'Introduce un nombre.';

  @override
  String get equipmentKindMissing => 'Elige un tipo.';

  @override
  String equipmentDeleteQuestion(String name) {
    return '¿Eliminar $name? Seguirá en las inmersiones anteriores.';
  }

  @override
  String get equipmentKindSuit => 'Traje';

  @override
  String get equipmentKindBcd => 'Chaleco';

  @override
  String get equipmentKindRegulator => 'Regulador';

  @override
  String get equipmentKindComputer => 'Ordenador de buceo';

  @override
  String get equipmentKindTank => 'Botella';

  @override
  String get equipmentKindMask => 'Máscara';

  @override
  String get equipmentKindFins => 'Aletas';

  @override
  String get equipmentKindLight => 'Linterna';

  @override
  String get equipmentKindOther => 'Otro';

  @override
  String get fieldWeight => 'Lastre (kg)';

  @override
  String get fieldWeightImperial => 'Lastre (lb)';

  @override
  String weightLastAt(String site, String weight) {
    return 'La última vez en $site: $weight';
  }

  @override
  String get weightApply => 'Aplicar';

  @override
  String get fieldEquipment => 'Equipo';

  @override
  String get equipmentNoneInForm =>
      'Todavía no hay equipo. Añádelo en tu perfil.';

  @override
  String get equipmentCreateLink => 'Añadir equipo';

  @override
  String get detailWeight => 'Lastre';

  @override
  String get importedNew => 'Nueva';

  @override
  String get importedNewSemantics => 'Recién importada';

  @override
  String get feedbackBugEntry => 'Informar de un error';

  @override
  String get feedbackIdeaEntry => 'Sugerir una mejora';

  @override
  String get feedbackBugField => '¿Qué ha pasado?';

  @override
  String get feedbackBugHint =>
      'p. ej., al transferir desde el EON Core, la app se detiene tras tres inmersiones.';

  @override
  String get feedbackBugMissing => 'Describe brevemente qué ha pasado.';

  @override
  String get feedbackIdeaField => 'Tu idea';

  @override
  String get feedbackIdeaHint =>
      'p. ej., me gustaría anotar la visibilidad de cada inmersión.';

  @override
  String get feedbackIdeaMissing => 'Describe brevemente tu idea.';

  @override
  String get feedbackAttachLog => 'Adjuntar registro de diagnóstico';

  @override
  String get feedbackAttachLogHint =>
      'No contiene lugares, nombres ni datos de salud.';

  @override
  String get feedbackViewLog => 'Ver registro';

  @override
  String get feedbackPrepare => 'Preparar correo';

  @override
  String feedbackPrepareNote(String address) {
    return 'Tu app de correo se abre con el mensaje para $address. No se envía nada hasta que toques Enviar allí.';
  }

  @override
  String get feedbackNoMailTitle => 'No se encontró ninguna app de correo';

  @override
  String feedbackNoMailBody(String address) {
    return 'Escribe a $address.';
  }

  @override
  String get feedbackCopyAddress => 'Copiar dirección';

  @override
  String get feedbackAddressCopied => 'Dirección copiada';

  @override
  String get feedbackClose => 'Cerrar';

  @override
  String get healthIntro =>
      'DiveDown lee las inmersiones de tu Apple Watch en Apple Health: profundidad, temperatura del agua y pulso. DiveDown no escribe nada en Apple Health.';

  @override
  String get healthDepthLimit =>
      'Apple Health registra profundidades solo hasta unos 40 m.';

  @override
  String get healthDepthLimitImperial =>
      'Apple Health registra profundidades solo hasta unos 130 ft.';

  @override
  String get healthPeriodTitle => 'PERIODO';

  @override
  String healthPeriodSince(String date) {
    return 'Desde la última importación (desde el $date)';
  }

  @override
  String get healthPeriodYear => 'Últimos 12 meses';

  @override
  String get healthSearch => 'Buscar inmersiones';

  @override
  String get healthSearching => 'Buscando en Apple Health …';

  @override
  String get healthNone =>
      'No se encontraron inmersiones en el periodo elegido.';

  @override
  String get healthNoneHint =>
      'El Apple Watch Ultra registra las inmersiones con la app Profundidad o con una app de buceo.';

  @override
  String get healthNoneAccess =>
      '¿Falta el acceso? Permítelo en la app Salud → Perfil → Apps → DiveDown.';

  @override
  String get healthNeedsNewerIos => 'Requiere iOS 17 o posterior.';

  @override
  String get healthFailed => 'No se pudo leer Apple Health.';

  @override
  String healthSkippedNoDepth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omitieron $count entrenamientos sin profundidad.',
      one: 'Se omitió 1 entrenamiento sin profundidad.',
    );
    return '$_temp0';
  }

  @override
  String get previewSourceHealth => 'De Apple Health';

  @override
  String get chipPulse => 'Pulso';

  @override
  String get valuePulse => 'Pulso';

  @override
  String get statsTitle => 'Estadísticas';

  @override
  String get statsEmpty =>
      'Todavía no hay estadísticas. Crecen con tus inmersiones.';

  @override
  String get statsRecords => 'RÉCORDS';

  @override
  String get statsDeepest => 'Inmersión más profunda';

  @override
  String get statsLongest => 'Inmersión más larga';

  @override
  String get statsColdest => 'Agua más fría';

  @override
  String get statsCountries => 'Países';

  @override
  String statsDiveRef(String number, String site) {
    return '#$number · $site';
  }

  @override
  String get statsPerYear => 'POR AÑO';

  @override
  String statsYearSpoken(String year, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count inmersiones',
      one: '1 inmersión',
    );
    return '$year: $_temp0';
  }

  @override
  String get statsSites => 'PUNTOS DE INMERSIÓN';

  @override
  String statsTimes(int count) {
    return '$count×';
  }

  @override
  String get statsAir => 'CONSUMO DE AIRE';

  @override
  String statsAirLine(String average, String latest) {
    return 'Media $average · última $latest';
  }

  @override
  String get statsAirNone =>
      'Para la evolución hacen falta al menos dos inmersiones con presión y tamaño de la botella.';

  @override
  String get fieldVisibility => 'Visibilidad';

  @override
  String get visibilityPoor => 'mala (< 5 m)';

  @override
  String get visibilityPoorImperial => 'mala (< 15 ft)';

  @override
  String get visibilityModerate => 'regular (5–10 m)';

  @override
  String get visibilityModerateImperial => 'regular (15–30 ft)';

  @override
  String get visibilityGood => 'buena (10–20 m)';

  @override
  String get visibilityGoodImperial => 'buena (30–65 ft)';

  @override
  String get visibilityExcellent => 'muy buena (> 20 m)';

  @override
  String get visibilityExcellentImperial => 'muy buena (> 65 ft)';

  @override
  String get visibilityShortPoor => 'Visibilidad mala';

  @override
  String get visibilityShortModerate => 'Visibilidad regular';

  @override
  String get visibilityShortGood => 'Visibilidad buena';

  @override
  String get visibilityShortExcellent => 'Visibilidad muy buena';

  @override
  String get fieldCurrent => 'Corriente';

  @override
  String get currentNone => 'ninguna';

  @override
  String get currentLight => 'ligera';

  @override
  String get currentModerate => 'moderada';

  @override
  String get currentStrong => 'fuerte';

  @override
  String get currentShortNone => 'sin corriente';

  @override
  String get currentShortLight => 'Corriente ligera';

  @override
  String get currentShortModerate => 'Corriente moderada';

  @override
  String get currentShortStrong => 'Corriente fuerte';

  @override
  String get fieldDiveKinds => 'Tipo de inmersión';

  @override
  String get diveKindReef => 'Arrecife';

  @override
  String get diveKindWreck => 'Pecio';

  @override
  String get diveKindWall => 'Pared';

  @override
  String get diveKindCave => 'Cueva';

  @override
  String get diveKindNight => 'Nocturna';

  @override
  String get diveKindLake => 'Lago';

  @override
  String get diveKindTraining => 'Formación';

  @override
  String get diveKindDrift => 'Deriva';

  @override
  String get detailConditions => 'CONDICIONES';

  @override
  String conditionsLastAt(String site, String conditions) {
    return 'La última vez en $site: $conditions';
  }

  @override
  String visibilityDetail(String level) {
    return 'Visibilidad $level';
  }

  @override
  String get statsLoadError => 'No se pudieron cargar las estadísticas.';

  @override
  String get shareDiveTooltip => 'Compartir inmersión';

  @override
  String get shareTitle => 'Compartir inmersión';

  @override
  String get shareAction => 'Compartir';

  @override
  String get sharePickPhoto => 'Elegir foto';

  @override
  String get shareRemovePhoto => 'Quitar foto';

  @override
  String get shareSize => 'Tamaño';

  @override
  String get shareOpacity => 'Opacidad';

  @override
  String get sharePosition => 'Posición';

  @override
  String get sharePositionTop => 'Arriba';

  @override
  String get sharePositionMiddle => 'Centro';

  @override
  String get sharePositionBottom => 'Abajo';

  @override
  String shareSizeValue(int percent) {
    return 'Tamaño $percent por ciento';
  }

  @override
  String shareOpacityValue(int percent) {
    return 'Opacidad $percent por ciento';
  }

  @override
  String get sharePreviewPhoto =>
      'Vista previa: datos de la inmersión sobre la foto';

  @override
  String get sharePreviewPlain =>
      'Vista previa: datos de la inmersión sobre fondo de color';

  @override
  String shareCardSemantics(String position, int percent) {
    return 'Datos de la inmersión, posición $position, tamaño $percent %';
  }

  @override
  String get sharePhotoFailed => 'No se pudo abrir la foto.';

  @override
  String get shareFailed => 'No se pudo compartir. Inténtalo de nuevo.';

  @override
  String shareCardFallbackTitle(int number) {
    return 'Inmersión #$number';
  }

  @override
  String get shareCardFallbackTitleNoNumber => 'Inmersión';

  @override
  String get shareCardMax => 'máx.';

  @override
  String get shareCardDuration => 'Duración';

  @override
  String get shareCardWater => 'Agua';

  @override
  String get shareCardBrand => 'DiveDown';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Como el dispositivo';

  @override
  String get units => 'Unidades';

  @override
  String get unitsMetric => 'Métrico';

  @override
  String get unitsImperial => 'Imperial';

  @override
  String get unitsMetricHint => 'm, bar, °C, kg';

  @override
  String get unitsImperialHint => 'ft, psi, °F, lb';

  @override
  String get formatDate => 'dd/MM/yyyy';

  @override
  String get formatShortDate => 'dd/MM';

  @override
  String get formatSpokenDate => 'd \'de\' MMMM';

  @override
  String get decimalSeparator => ',';

  @override
  String get gasAir => 'Aire';

  @override
  String get feedbackSubjectBug => 'DiveDown: Error';

  @override
  String get feedbackSubjectIdea => 'DiveDown: Sugerencia';

  @override
  String get backupFilePrefix => 'DiveDown-Copia';

  @override
  String get diagnosticsFilePrefix => 'DiveDown-Diagnostico';

  @override
  String get fieldPartners => 'Compañeros de buceo';

  @override
  String get partnerAddField => 'Añadir nombre';

  @override
  String partnerCreateAs(String name, String role) {
    return 'Añadir «$name» como $role';
  }

  @override
  String partnerRemove(String name, String role) {
    return 'Quitar a $name, $role';
  }

  @override
  String get partnerRoleBuddy => 'Compañero';

  @override
  String get partnerRoleGuide => 'Guía';

  @override
  String get sectionPartners => 'COMPAÑEROS DE BUCEO';

  @override
  String get partnersEmpty =>
      'Todavía no hay compañeros de buceo. Se añaden en la inmersión.';

  @override
  String get partnerEditTitle => 'Editar compañero';

  @override
  String get partnerNameField => 'Nombre';

  @override
  String get partnerNameMissing => 'Introduce un nombre.';

  @override
  String get partnerNameTaken => 'Este compañero ya existe.';

  @override
  String partnerDeleteQuestion(String name) {
    return '¿Eliminar a $name? El nombre seguirá en las inmersiones anteriores.';
  }

  @override
  String partnerWithRole(String name, String role) {
    return '$name · $role';
  }

  @override
  String get sectionCertifications => 'TITULACIONES';

  @override
  String get certificationsEmpty => 'Todavía no hay titulaciones.';

  @override
  String get certificationAdd => 'Añadir titulación';

  @override
  String get certificationNewTitle => 'Nueva titulación';

  @override
  String get certificationEditTitle => 'Editar titulación';

  @override
  String get certificationOrgField => 'Organización (p. ej. PADI, SSI, CMAS)';

  @override
  String get certificationNameField => 'Nivel / nombre (p. ej. AOWD)';

  @override
  String get certificationNumberField => 'Número (opcional)';

  @override
  String get certificationDateField => 'Fecha de emisión (opcional)';

  @override
  String get certificationDatePick => 'Elegir fecha';

  @override
  String get certificationDateClear => 'Quitar fecha';

  @override
  String get certificationNotesField => 'Notas (opcional)';

  @override
  String get certificationOrgMissing => 'Introduce una organización.';

  @override
  String get certificationNameMissing => 'Introduce un nivel o nombre.';

  @override
  String certificationDeleteQuestion(String name) {
    return '¿Eliminar la titulación «$name»?';
  }

  @override
  String get certificationCardField => 'Imagen de la tarjeta (opcional)';

  @override
  String get certificationCardHint =>
      'Guarda sin conexión una foto o tarjeta compartida (p. ej. de la app de PADI). La ubicación y los datos de la cámara no se guardan.';

  @override
  String get certificationCardPick => 'Elegir imagen';

  @override
  String get certificationCardChange => 'Cambiar imagen';

  @override
  String get certificationCardRemove => 'Quitar imagen';

  @override
  String get certificationCardShow => 'Ver tarjeta a pantalla completa';

  @override
  String get certificationCardTooLarge => 'La imagen es demasiado grande.';

  @override
  String get certificationCardUnreadable => 'No se pudo leer esta imagen.';

  @override
  String get certificationCardZoomHint => 'Pellizca para ampliar';

  @override
  String get detailSurfaceInterval => 'Intervalo en superficie';

  @override
  String get detailPreviousDive => 'Inmersión anterior';

  @override
  String get detailNextDive => 'Siguiente inmersión';

  @override
  String get detailOpenMap => 'Abrir en mapa';

  @override
  String get statsWorldMap => 'LUGARES DE BUCEO';

  @override
  String statsMapCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares en el mapa',
      one: '1 lugar en el mapa',
    );
    return '$_temp0';
  }

  @override
  String get logbookSearchAction => 'Buscar inmersiones';

  @override
  String get logbookSearchHint => 'Lugar, notas, compañero …';

  @override
  String get logbookSearchClear => 'Borrar búsqueda';

  @override
  String get logbookFilterAllYears => 'Todos los años';

  @override
  String get logbookFilterRatingHigh => '4+ ★';

  @override
  String get logbookFilterEmpty =>
      'Ninguna inmersión coincide con la búsqueda.';

  @override
  String get logbookFilterReset => 'Restablecer filtros';

  @override
  String logbookFilterCount(int shown, int total) {
    return '$shown de $total';
  }

  @override
  String get exportEntry => 'Exportar diario';

  @override
  String get exportSheetTitle => 'Exportar diario';

  @override
  String get exportCsvTitle => 'Tabla CSV';

  @override
  String get exportCsvSubtitle => 'Para Excel, Numbers y hojas de cálculo';

  @override
  String get exportUddfTitle => 'Archivo de buceo UDDF';

  @override
  String get exportUddfSubtitle =>
      'Estándar abierto con perfiles para otras apps de buceo';

  @override
  String get exportEmpty => 'Todavía no hay inmersiones para exportar.';

  @override
  String get exportFailed => 'No se pudo exportar. Inténtalo de nuevo.';

  @override
  String get exportFilePrefix => 'DiveDown-Export';

  @override
  String get previewSetPartners => 'Compañeros para seleccionados';

  @override
  String get previewSetEquipment => 'Equipo para seleccionados';

  @override
  String previewPartnersTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Compañeros para $count inmersiones',
      one: 'Compañeros para 1 inmersión',
    );
    return '$_temp0';
  }

  @override
  String previewEquipmentTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Equipo para $count inmersiones',
      one: 'Equipo para 1 inmersión',
    );
    return '$_temp0';
  }

  @override
  String get previewUseDefaultEquipment => 'Elegir equipo habitual';

  @override
  String get previewApply => 'Aplicar';

  @override
  String get previewClearSelection => 'Vaciar selección';

  @override
  String previewEquipmentCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count piezas de equipo',
      one: '1 pieza de equipo',
    );
    return '$_temp0';
  }
}
