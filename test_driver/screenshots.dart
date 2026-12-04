// Host side of the App Store screenshots (T45): stores every picture the
// app takes as build/screenshots/<name>.png; a name like `en/01-logbuch`
// goes into a folder per language (T75).
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final file = File('build/screenshots/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    return true;
  },
);
