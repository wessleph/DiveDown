import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';
import '../../domain/certification/certification.dart';
import '../../domain/dive/dive.dart';
import '../../domain/dive/diver.dart';
import '../../l10n/app_localizations.dart';
import '../common/app_formats.dart';
import '../common/tab_app_bar.dart';
import '../logbook/statistics_screen.dart';
import '../settings/certification_card_viewer.dart';
import '../settings/certification_edit_screen.dart';
import '../settings/equipment_edit_screen.dart';
import '../settings/equipment_texts.dart';
import '../settings/partner_edit_screen.dart';
import '../settings/partner_texts.dart';
import '../settings/settings_screen.dart';

/// Personal diver hub (v1.3): diver summary, certification wallet, equipment
/// and dive partners.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  static const path = '/profile';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final diver = ref.watch(activeDiverProvider).value;
    final dives = ref.watch(logbookProvider).value ?? const <Dive>[];

    return Scaffold(
      appBar: tabAppBar(
        l10n.navProfile,
        actions: [
          IconButton(
            tooltip: l10n.navSettings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.go(SettingsScreen.path),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (diver != null) _DiverHeroCard(diver: diver, dives: dives),
          _Section(l10n.sectionCertifications),
          const _CertificationWallet(),
          _Section(l10n.settingsSectionEquipment),
          const _EquipmentGroup(),
          _Section(l10n.sectionPartners),
          const _PartnerGroup(),
        ],
      ),
    );
  }
}

class _DiverHeroCard extends StatelessWidget {
  const _DiverHeroCard({required this.diver, required this.dives});

  final Diver diver;
  final List<Dive> dives;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final totalS = dives.fold<int>(0, (sum, d) => sum + d.durationS);
    final initial = diver.name.trim().isEmpty
        ? '?'
        : diver.name.trim().characters.first.toUpperCase();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
      child: Material(
        color: colors.surfaceTint,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: dives.isEmpty ? null : () => context.go(StatisticsScreen.path),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: theme.colorScheme.onPrimary,
                      child: Text(
                        initial,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        diver.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (dives.isNotEmpty)
                      Icon(
                        Icons.chevron_right,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                  ],
                ),
                if (dives.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _StatPill(
                        icon: Icons.scuba_diving,
                        text:
                            '${dives.length} ${l10n.logbookTileDives(dives.length)}',
                      ),
                      _StatPill(
                        icon: Icons.timer_outlined,
                        text:
                            '${context.units.underwater(totalS)} ${l10n.logbookTileUnderwater}',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.surfaceRaised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: colors.depth),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Certification wallet: cards with images show a rich visual card (1 tap to
/// open fullscreen with zoom and number); cards without images show a clean
/// digital badge card.
class _CertificationWallet extends ConsumerWidget {
  const _CertificationWallet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final certs = ref.watch(certificationListProvider).value ?? const [];

    if (certs.isEmpty) {
      return _Group(
        children: [
          ListTile(title: Text(l10n.certificationsEmpty)),
          _AddRow(
            label: l10n.certificationAdd,
            onTap: () => context.push(CertificationEditScreen.newPath),
          ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final cert in certs) ...[
            _CertificationCard(certification: cert),
            const SizedBox(height: 10),
          ],
          Material(
            color: theme.extension<DiveColors>()!.surfaceRaised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: theme.extension<DiveColors>()!.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: _AddRow(
              label: l10n.certificationAdd,
              onTap: () => context.push(CertificationEditScreen.newPath),
            ),
          ),
        ],
      ),
    );
  }
}

class _CertificationCard extends StatelessWidget {
  const _CertificationCard({required this.certification});

  final Certification certification;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.extension<DiveColors>()!;
    final image = certification.cardImage;
    final hasImage = image != null;

    void openEdit() =>
        context.push(CertificationEditScreen.pathFor(certification.id!));
    void openViewer() =>
        CertificationCardViewer.show(context, certification, onEdit: openEdit);

    return Material(
      color: colors.surfaceRaised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasImage ? openViewer : openEdit,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasImage)
              Container(
                color: Colors.black,
                padding: const EdgeInsets.all(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(image, fit: BoxFit.contain),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
              child: Row(
                children: [
                  if (!hasImage) ...[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.surfaceTint,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        Icons.workspace_premium_outlined,
                        color: colors.depth,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${certification.organization} · ${certification.name}',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (certification.number != null ||
                            certification.issuedOn != null) ...[
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 8,
                            runSpacing: 2,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (certification.number != null)
                                Text(
                                  '#${certification.number}',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (certification.issuedOn != null)
                                Text(
                                  l10n.dateFormat.format(
                                    certification.issuedOn!,
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceMuted,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasImage)
                    IconButton(
                      tooltip: l10n.certificationCardShow,
                      icon: const Icon(Icons.fullscreen),
                      onPressed: openViewer,
                    ),
                  IconButton(
                    tooltip: l10n.detailEdit,
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: openEdit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Equipment list with „Ausrüstung hinzufügen“ (ADR 0007).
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
        _AddRow(
          label: l10n.equipmentAdd,
          onTap: () => context.push(EquipmentEditScreen.newPath),
        ),
      ],
    );
  }
}

/// Dive partners; they are added on a dive (T78, ADR 0011).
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

class _AddRow extends StatelessWidget {
  const _AddRow({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Icon(Icons.add, color: primary),
      title: Text(
        label,
        style: TextStyle(color: primary, fontWeight: FontWeight.w700),
      ),
      onTap: onTap,
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 6),
        child: Text(
          title,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            fontWeight: FontWeight.w700,
            letterSpacing: 1,
          ),
        ),
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<DiveColors>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Material(
        color: colors.surfaceRaised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.outline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: colors.outline),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}
