import 'package:divedown/app/theme.dart';
import 'package:divedown/features/common/dive_date_picker.dart';
import 'package:divedown/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'showDiveDatePicker keeps full calendar height when bottom viewInsets '
    'are non-zero (open or dismissing keyboard on Android/iOS)',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      // Simulate an open/stale 350 dp soft keyboard when opening the calendar.
      tester.view.viewInsets = const FakeViewPadding(bottom: 350);
      addTearDown(tester.view.reset);

      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: buildLightTheme(),
          locale: const Locale('de'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  TextField(focusNode: focusNode),
                  TextButton(
                    onPressed: () => showDiveDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 12, 20),
                      firstDate: DateTime(1950),
                      lastDate: DateTime(2027, 12, 31),
                    ),
                    child: const Text('Datum wählen'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      focusNode.requestFocus();
      await tester.pump();
      expect(focusNode.hasFocus, isTrue);

      await tester.tap(find.text('Datum wählen'));
      await tester.pumpAndSettle();

      // Text field focus was cleared before opening.
      expect(focusNode.hasFocus, isFalse);

      // The visible dialog card keeps its full M3 calendar height (~568 dp)
      // instead of getting squeezed to ~360 dp by the 350 dp keyboard inset.
      final dialogCard = find
          .descendant(
            of: find.byType(DatePickerDialog),
            matching: find.byType(Material),
          )
          .first;
      expect(tester.getRect(dialogCard).height, greaterThanOrEqualTo(500));

      // Day rows have proper vertical spacing (not clipped in half).
      final day1 = tester.getRect(find.text('1').first);
      final day8 = tester.getRect(find.text('8').first);
      expect(day8.top - day1.top, greaterThanOrEqualTo(36));

      // Switching to keyboard text-input mode restores viewInsets so the
      // compact input card sits above the 350 dp keyboard.
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(tester.getRect(dialogCard).bottom, lessThanOrEqualTo(780 - 350));
    },
  );
}
