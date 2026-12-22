import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../app/providers.dart';
import '../../domain/diagnostics/diagnostic_log.dart';
import '../../domain/dive/dive.dart';
import '../../domain/export/csv_exporter.dart';
import '../../domain/export/uddf_exporter.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';

enum _ExportFormat { csv, uddf }

/// Opens the export format picker (CSV or UDDF 3.2.1) and shares the
/// generated file via the system share sheet (v1.3).
Future<void> showExportLogbook(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final diver = await ref.read(activeDiverProvider.future);
  if (diver == null || !context.mounted) return;

  final divesSummary = await ref.read(logbookProvider.future);
  if (!context.mounted) return;
  if (divesSummary.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l10n.exportEmpty)));
    return;
  }

  final format = await showModalBottomSheet<_ExportFormat>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    builder: (context) => SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.exportSheetTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.table_chart_outlined),
            title: Text(l10n.exportCsvTitle),
            subtitle: Text(l10n.exportCsvSubtitle),
            onTap: () => Navigator.pop(context, _ExportFormat.csv),
          ),
          ListTile(
            leading: const Icon(Icons.code),
            title: Text(l10n.exportUddfTitle),
            subtitle: Text(l10n.exportUddfSubtitle),
            onTap: () => Navigator.pop(context, _ExportFormat.uddf),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (format == null || !context.mounted) return;

  final units = context.units.system;
  final diveRepo = ref.read(diveRepositoryProvider);
  final equipmentRepo = ref.read(equipmentRepositoryProvider);
  final certRepo = ref.read(certificationRepositoryProvider);
  final shareFile = ref.read(shareFileProvider);
  final log = ref.read(diagnosticLogProvider);

  try {
    final fullDives = <Dive>[];
    final equipmentNamesByDive = <String, List<String>>{};
    final equipmentIdsByDive = <String, List<String>>{};
    for (final summary in divesSummary) {
      final id = summary.id;
      if (id == null) continue;
      final full = await diveRepo.findById(id);
      if (full == null) continue;
      fullDives.add(full);
      final eq = await equipmentRepo.forDive(id);
      if (eq.isNotEmpty) {
        equipmentNamesByDive[id] = [for (final e in eq) e.name];
        equipmentIdsByDive[id] = [
          for (final e in eq)
            if (e.id != null) e.id!,
        ];
      }
    }

    final stamp = DateFormat('yyyy-MM-dd').format(clock.now());
    final String content;
    final String fileName;
    if (format == _ExportFormat.csv) {
      content = exportDivesToCsv(
        fullDives,
        units: units,
        equipmentByDive: equipmentNamesByDive,
      );
      fileName = '${l10n.exportFilePrefix}-$stamp.csv';
    } else {
      final equipment = await equipmentRepo.list(diver.id!);
      final certs = await certRepo.list(diver.id!);
      final info = ref.read(appInfoProvider).value;
      content = exportDivesToUddf(
        diver: diver,
        dives: fullDives,
        equipment: equipment,
        certifications: certs,
        equipmentIdsByDive: equipmentIdsByDive,
        appVersion: info?.version ?? '1.3.1',
        generatedAt: clock.now(),
      );
      fileName = '${l10n.exportFilePrefix}-$stamp.uddf';
    }

    await shareFile(fileName, Uint8List.fromList(utf8.encode(content)));
    await log.log(
      appLogCategory,
      LogLevel.info,
      'logbook exported: ${format.name}',
    );
  } on Object catch (error) {
    await log.log(
      appLogCategory,
      LogLevel.error,
      'export failed: ${error.runtimeType}',
    );
    if (context.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportFailed)));
    }
  }
}
