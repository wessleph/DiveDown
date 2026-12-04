import 'package:flutter/widgets.dart';

import '../domain/settings/app_settings.dart';

/// The app language for the phone's [device] languages and the diver's
/// [choice] (ADR 0009): the chosen language, otherwise the first of
/// German, English and Spanish in the phone's list, otherwise English.
Locale resolveAppLocale(List<Locale> device, AppLanguage choice) {
  if (choice != AppLanguage.system) return Locale(choice.name);
  for (final locale in device) {
    if (const ['de', 'en', 'es'].contains(locale.languageCode)) {
      return Locale(locale.languageCode);
    }
  }
  return const Locale('en');
}
