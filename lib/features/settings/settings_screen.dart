import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/dive/diver.dart';
import '../../domain/settings/app_settings.dart';
import '../../domain/units/unit_formatter.dart';
import '../common/save_failed_dialog.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/tour_screen.dart';
import 'backup_flows.dart';
import 'certification_card_viewer.dart';
import 'certification_edit_screen.dart';
import 'diagnostics_screen.dart';
import 'export_flows.dart';
import 'equipment_edit_screen.dart';
import 'equipment_texts.dart';
import 'partner_edit_screen.dart';
import 'partner_texts.dart';
import 'feedback_screen.dart';
import '../common/app_formats.dart';

/// Einstellungen (ui-spec §5.11): one diver per app, devices, appearance
/// and „Über DiveDown“. Backup (T11) and diagnostic logs (T10) follow.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const path = '/settings';

  static final privacyUrl = Uri.parse(
    'https://wessleph.github.io/DiveDown/datenschutz/',
  );
  static final sourceUrl = Uri.parse('https://github.com/wessleph/DiveDown');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final diver = ref.watch(activeDiverProvider).value;
    final open = ref.watch(urlOpenerProvider);
    final info = ref.watch(appInfoProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.navSettings,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _Section(l10n.settingsSectionDiver),
          if (diver != null) _DiverGroup(diver: diver),
          _Section(l10n.settingsSectionEquipment),
          const _EquipmentGroup(),
          _Section(l10n.sectionPartners),
          const _PartnerGroup(),
          _Section(l10n.sectionCertifications),
          const _CertificationGroup(),
          _Section(l10n.settingsSectionDevices),
          const _Devices(),
          _Section(l10n.settingsSectionData),
          _Group(
            children: [
              ListTile(
                leading: const Icon(Icons.save_alt),
                title: Text(l10n.backupEntry),
                onTap: () => showCreateBackup(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.restore),
                title: Text(l10n.restoreEntry),
                onTap: () => runRestore(context, ref),
              ),
              ListTile(
                leading: const Icon(Icons.file_upload_outlined),
                title: Text(l10n.exportEntry),
                onTap: () => showExportLogbook(context, ref),
              ),
            ],
          ),
          _Section(l10n.settingsSectionHelp),
          _Group(
            children: [
              ListTile(
                leading: const Icon(Icons.explore_outlined),
                title: Text(l10n.tourEntry),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(TourScreen.path),
              ),
              ListTile(
                leading: const Icon(Icons.report_outlined),
                title: Text(l10n.feedbackBugEntry),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(FeedbackScreen.bugPath),
              ),
              ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: Text(l10n.feedbackIdeaEntry),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(FeedbackScreen.ideaPath),
              ),
              ListTile(
                leading: const Icon(Icons.bug_report_outlined),
                title: Text(l10n.diagnosticsTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(DiagnosticsScreen.path),
              ),
            ],
          ),
          _Section(l10n.settingsSectionAppearance),
          const _Appearance(),
          const SizedBox(height: 10),
          const _Language(),
          _Section(l10n.settingsSectionAbout),
          _Group(
            children: [
              if (info != null) ...[
                _AboutRow(l10n.settingsVersion(info.version)),
                _AboutRow(l10n.settingsLibdc(info.libdivecomputer)),
              ],
              _AboutRow(l10n.settingsLicence),
              _AboutRow(
                l10n.settingsLicences,
                icon: Icons.chevron_right,
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: l10n.appTitle,
                ),
              ),
              _AboutRow(
                l10n.settingsPrivacy,
                icon: Icons.open_in_new,
                onTap: () => open(privacyUrl),
              ),
              _AboutRow(
                l10n.settingsSource,
                icon: Icons.open_in_new,
                onTap: () => open(sourceUrl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Smaller row of „Über DiveDown“ (T71): 48 dp only where it can be tapped.
class _AboutRow extends StatelessWidget {
  const _AboutRow(this.text, {this.icon, this.onTap});

  final String text;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    minTileHeight: onTap == null ? 36 : 48,
    minVerticalPadding: 8,
    visualDensity: VisualDensity.standard,
    title: Text(
      text,
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
    ),
    trailing: icon == null ? null : Icon(icon, size: 20),
    onTap: onTap,
  );
}

/// Small upper-case section title (Riff, ui-spec §1).
class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        child: Text(
          text,
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
            color: theme.extension<DiveColors>()!.onSurfaceMuted,
          ),
        ),
      ),
    );
  }
}

/// Rows of one section on a card.
class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).extension<DiveColors>()!.outline;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) Divider(height: 1, color: outline),
              child,
            ],
          ],
        ),
      ),
    );
  }
}

class _DiverGroup extends ConsumerWidget {
  const _DiverGroup({required this.diver});

  final Diver diver;

  Future<void> _failed(BuildContext context, WidgetRef ref, Object error) =>
      showSaveFailed(
        context,
        ref,
        error,
        what: 'diver',
        text: AppLocalizations.of(context).changeFailed,
      );

  Future<void> _rename(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _TextDialog(
        title: l10n.settingsRenameTitle,
        initial: diver.name,
        validate: (v) => v.trim().isEmpty ? l10n.welcomeNameMissing : null,
      ),
    );
    if (name == null || !context.mounted) return;
    // The page may be gone after the await; a dead ref throws (W14).
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref
          .read(diverRepositoryProvider)
          .update(diver.copyWith(name: name.trim()));
    } on Object catch (error) {
      if (context.mounted) await _failed(context, ref, error);
      return;
    }
    container.invalidate(activeDiverProvider);
  }

  Future<void> _startNumber(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final text = await showDialog<String>(
      context: context,
      builder: (context) => _TextDialog(
        title: l10n.settingsStartNumber,
        initial: '${diver.firstDiveNumber}',
        number: true,
        validate: (v) {
          final n = int.tryParse(v.trim());
          return n == null || n < 1 || n > 9999
              ? l10n.settingsStartNumberInvalid
              : null;
        },
      ),
    );
    if (text == null || !context.mounted) return;
    final start = int.parse(text.trim());
    final container = ProviderScope.containerOf(context, listen: false);
    // Read before any await: the page may be gone afterwards (review T50).
    final divers = ref.read(diverRepositoryProvider);
    if (start == diver.firstDiveNumber) return;

    final dives = await ref.read(logbookProvider.future);
    if (dives.isNotEmpty) {
      final numbers = [for (final d in dives) d.number!]..sort();
      if (!context.mounted) return;
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.settingsShiftTitle),
          content: Text(
            l10n.settingsShiftBody(
              numbers.first,
              numbers.last,
              start,
              start + numbers.length - 1,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.settingsShift),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    try {
      await divers.update(diver.copyWith(firstDiveNumber: start));
    } on Object catch (error) {
      if (context.mounted) await _failed(context, ref, error);
      return;
    }
    container.invalidate(activeDiverProvider);
    refreshDivesIn(container);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _Group(
      children: [
        ListTile(
          title: Text(l10n.settingsName),
          subtitle: Text(diver.name),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _rename(context, ref),
        ),
        ListTile(
          title: Text(l10n.settingsStartNumber),
          subtitle: Text(l10n.settingsStartNumberHint),
          trailing: Text(
            '${diver.firstDiveNumber}',
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          onTap: () => _startNumber(context, ref),
        ),
      ],
    );
  }
}

/// One-field dialog with inline validation; returns the text or null.
class _TextDialog extends StatefulWidget {
  const _TextDialog({
    required this.title,
    required this.initial,
    required this.validate,
    this.number = false,
  });

  final String title;
  final String initial;
  final String? Function(String) validate;
  final bool number;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = widget.validate(_controller.text);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: widget.number ? TextInputType.number : null,
        inputFormatters: widget.number
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        decoration: InputDecoration(errorText: error),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: error == null
              ? () => Navigator.pop(context, _controller.text)
              : null,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Equipment list with „Ausrüstung hinzufügen“ (ui-spec §5.11, T30).
class _EquipmentGroup extends ConsumerWidget {
  const _EquipmentGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final items = ref.watch(equipmentListProvider).value ?? const [];
    return _Group(
      children: [
        if (items.isEmpty) ListTile(title: Text(l10n.equipmentEmpty)),
        for (final e in items)
          ListTile(
            leading: Icon(equipmentKindIcon(e.kind), color: colors.depth),
            title: Text(e.name),
            // „Standard“ moves below when there is no room (T65.2).
            subtitle: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(equipmentKindLabel(l10n, e.kind)),
                if (e.isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: colors.surfaceTint,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      l10n.equipmentDefault,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(EquipmentEditScreen.pathFor(e.id!)),
          ),
        ListTile(
          leading: Icon(Icons.add, color: theme.colorScheme.primary),
          title: Text(
            l10n.equipmentAdd,
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          onTap: () => context.push(EquipmentEditScreen.newPath),
        ),
      ],
    );
  }
}

/// Dive partners; they are added on a dive (ui-spec §5.11, T78).
class _PartnerGroup extends ConsumerWidget {
  const _PartnerGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).extension<DiveColors>()!;
    final partners = ref.watch(partnerListProvider).value ?? const [];
    return _Group(
      children: [
        if (partners.isEmpty) ListTile(title: Text(l10n.partnersEmpty)),
        for (final p in partners)
          ListTile(
            leading: Icon(partnerRoleIcon(p.role), color: colors.depth),
            title: Text(p.name),
            subtitle: Text(partnerRoleLabel(l10n, p.role)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.push(PartnerEditScreen.pathFor(p.id!)),
          ),
      ],
    );
  }
}

/// Diving certifications / brevets with „Tauchschein hinzufügen“ (v1.3).
class _CertificationGroup extends ConsumerWidget {
  const _CertificationGroup();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final certs = ref.watch(certificationListProvider).value ?? const [];
    return _Group(
      children: [
        if (certs.isEmpty) ListTile(title: Text(l10n.certificationsEmpty)),
        for (final c in certs)
          ListTile(
            leading: c.cardImage != null
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      width: 48,
                      height: 32,
                      child: Image.memory(c.cardImage!, fit: BoxFit.cover),
                    ),
                  )
                : Icon(Icons.workspace_premium_outlined, color: colors.depth),
            title: Text('${c.organization} · ${c.name}'),
            subtitle:
                [
                  if (c.number != null) '#${c.number}',
                  if (c.issuedOn != null) l10n.dateFormat.format(c.issuedOn!),
                ].isEmpty
                ? null
                : Text(
                    [
                      if (c.number != null) '#${c.number}',
                      if (c.issuedOn != null)
                        l10n.dateFormat.format(c.issuedOn!),
                    ].join(' · '),
                  ),
            trailing: c.cardImage != null
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.certificationCardShow,
                        icon: const Icon(Icons.fullscreen),
                        onPressed: () => CertificationCardViewer.show(
                          context,
                          c,
                          onEdit: () => context.push(
                            CertificationEditScreen.pathFor(c.id!),
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  )
                : const Icon(Icons.chevron_right),
            onTap: () => context.push(CertificationEditScreen.pathFor(c.id!)),
          ),
        ListTile(
          leading: Icon(Icons.add, color: theme.colorScheme.primary),
          title: Text(
            l10n.certificationAdd,
            style: TextStyle(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          onTap: () => context.push(CertificationEditScreen.newPath),
        ),
      ],
    );
  }
}

class _Devices extends ConsumerWidget {
  const _Devices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final computers = ref.watch(knownComputersProvider).value ?? const [];
    if (computers.isEmpty) {
      return _Group(children: [ListTile(title: Text(l10n.settingsNoDevices))]);
    }
    return _Group(
      children: [
        for (final (:computer, :lastDive) in computers)
          ListTile(
            title: Text(computerLabel(computer)),
            subtitle: Text(
              lastDive == null
                  ? l10n.settingsNoDivesYet
                  : l10n.settingsLastDive(l10n.dateFormat.format(lastDive)),
            ),
            trailing: IconButton(
              tooltip: l10n.settingsForgetTooltip(computer.product),
              icon: const Icon(Icons.link_off),
              onPressed: () async {
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(l10n.settingsForgetTitle(computer.product)),
                    content: Text(l10n.settingsForgetBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l10n.cancel),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l10n.settingsForget),
                      ),
                    ],
                  ),
                );
                if (ok != true || !context.mounted) return;
                final container = ProviderScope.containerOf(
                  context,
                  listen: false,
                );
                await ref
                    .read(diveComputerRepositoryProvider)
                    .forget(computer.id);
                container.invalidate(knownComputersProvider);
              },
            ),
          ),
      ],
    );
  }
}

class _Appearance extends ConsumerWidget {
  const _Appearance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final mode = ref.watch(themeModeProvider).value ?? AppThemeMode.system;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: SegmentedButton<AppThemeMode>(
        segments: [
          ButtonSegment(
            value: AppThemeMode.system,
            label: Text(l10n.settingsThemeSystem),
          ),
          ButtonSegment(
            value: AppThemeMode.light,
            label: Text(l10n.settingsThemeLight),
          ),
          ButtonSegment(
            value: AppThemeMode.dark,
            label: Text(l10n.settingsThemeDark),
          ),
        ],
        selected: {mode},
        showSelectedIcon: false,
        onSelectionChanged: (s) async {
          try {
            await ref.read(themeModeProvider.notifier).set(s.single);
          } on Object catch (error) {
            if (!context.mounted) return;
            await showSaveFailed(
              context,
              ref,
              error,
              what: 'theme',
              text: l10n.changeFailed,
            );
          }
        },
      ),
    );
  }
}

/// „Sprache“ (ui-spec §5.11, ADR 0009): the phone's language or one of the
/// three app languages, each named in its own language. Below it „Einheiten“
/// (ADR 0010).
class _Language extends ConsumerWidget {
  const _Language();

  static String _name(AppLocalizations l10n, AppLanguage language) =>
      switch (language) {
        AppLanguage.system => l10n.settingsLanguageSystem,
        AppLanguage.de => 'Deutsch',
        AppLanguage.en => 'English',
        AppLanguage.es => 'Español',
      };

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    AppLanguage current,
  ) async {
    final l10n = AppLocalizations.of(context);
    final chosen = await showDialog<AppLanguage>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.settingsLanguage),
        children: [
          for (final language in AppLanguage.values)
            ListTile(
              title: Text(_name(l10n, language)),
              trailing: language == current ? const Icon(Icons.check) : null,
              selected: language == current,
              onTap: () => Navigator.of(context).pop(language),
            ),
        ],
      ),
    );
    if (chosen == null || chosen == current || !context.mounted) return;
    try {
      await ref.read(appLanguageProvider.notifier).set(chosen);
    } on Object catch (error) {
      if (!context.mounted) return;
      await showSaveFailed(
        context,
        ref,
        error,
        what: 'language',
        text: l10n.changeFailed,
      );
    }
  }

  Future<void> _chooseUnits(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final current = context.unitSystem;
    final chosen = await showDialog<UnitSystem>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.units),
        children: [
          for (final system in UnitSystem.values)
            ListTile(
              title: Text(unitSystemLabel(l10n, system)),
              subtitle: Text(switch (system) {
                UnitSystem.metric => l10n.unitsMetricHint,
                UnitSystem.imperial => l10n.unitsImperialHint,
              }),
              trailing: system == current ? const Icon(Icons.check) : null,
              selected: system == current,
              onTap: () => Navigator.of(context).pop(system),
            ),
        ],
      ),
    );
    if (chosen == null || chosen == current || !context.mounted) return;
    try {
      await ref.read(unitSystemProvider.notifier).set(chosen);
    } on Object catch (error) {
      if (!context.mounted) return;
      await showSaveFailed(
        context,
        ref,
        error,
        what: 'units',
        text: l10n.changeFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(appLanguageProvider).value ?? AppLanguage.system;
    return _Group(
      children: [
        ListTile(
          leading: const Icon(Icons.language),
          title: Text(l10n.settingsLanguage),
          subtitle: Text(_name(l10n, current)),
          onTap: () => _choose(context, ref, current),
        ),
        ListTile(
          leading: const Icon(Icons.straighten),
          title: Text(l10n.units),
          subtitle: Text(unitSystemLabel(l10n, context.unitSystem)),
          onTap: () => _chooseUnits(context, ref),
        ),
      ],
    );
  }
}
