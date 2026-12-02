import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_theme.dart';
import '../application/workspace_controller.dart';
import '../domain/activity_repository.dart';
import '../domain/day_stats.dart';
import 'components.dart';
import 'motion.dart';
import 'popup_preview.dart';

/// Page 2: check-in preset cards and custom interval, Appearance (Light /
/// Dark / System default), "Start with Windows" and "Your data" cards, a live
/// miniature of the check-in popup with its preview button, then the version
/// line. Two top-aligned columns when the page is at least [twoColumnWidth]
/// wide, one full-width column below.
class PreferencesView extends StatelessWidget {
  const PreferencesView({super.key, required this.model});
  final WorkspaceController model;

  /// Page width from which the cards split into two columns (ui.md). The
  /// shell caps the page at 1200px, so each column is at most 588px.
  static const twoColumnWidth = 960.0;
  static const columnGap = 24.0;

  @override
  Widget build(BuildContext context) => settings(context);

  /// A card with a tonal leading icon, heading, explanatory line and an
  /// optional trailing control (wrapping under the text when narrow), then
  /// optional children.
  Widget section(
    BuildContext context,
    IconData icon,
    String title,
    String description, {
    Widget? trailing,
    List<Widget> children = const [],
  }) {
    final p = context.palette;
    final text = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: p.paper,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: p.ink, size: 22),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: display(20)),
              const SizedBox(height: 4),
              Text(description, style: body(14, color: p.muted)),
            ],
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: panel(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (trailing == null)
              text
            else
              LayoutBuilder(
                builder: (context, constraints) => constraints.maxWidth < 480
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          text,
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.only(left: 60),
                            child: trailing,
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(child: text),
                          const SizedBox(width: 24),
                          trailing,
                        ],
                      ),
              ),
            if (children.isNotEmpty) const SizedBox(height: 20),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget settings(BuildContext context) {
    final p = context.palette;
    final checkIns = section(
      context,
      Icons.notifications_active_outlined,
      'Check-ins',
      'Every ${model.store.intervalMinutes} minutes. Next check-in at '
          '${model.nextCheckIn}.',
      children: [intervalSettings(context)],
    );
    final appearance = section(
      context,
      Icons.contrast_rounded,
      'Appearance',
      'Light, dark, or the same as Windows. Changes apply right away.',
      children: [appearanceSettings(context)],
    );
    final startup = section(
      context,
      Icons.power_settings_new_rounded,
      'Start with Windows',
      'Opens in the tray when you sign in; the first run each day '
          'shows today’s list. Closing the window keeps FocusTrack in '
          'the tray and check-ins still appear. Quit from the tray menu.',
      trailing: Semantics(
        label: 'Start with Windows',
        child: Switch(
          value: model.startup,
          onChanged: model.busy ? null : model.setStartup,
        ),
      ),
    );
    final data = section(
      context,
      Icons.lock_outline_rounded,
      'Your data',
      'Notes and tasks stay on this computer, in one JSON file. The '
          'previous save is kept beside it as a backup.',
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: p.paper,
            border: Border.all(color: p.rule),
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            model.store.path,
            style: TextStyle(
              fontFamily: 'Consolas',
              fontSize: 12,
              color: p.ink,
              height: 1.6,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => model.desktop.openFolder(model.store.directoryPath),
          icon: const Icon(Icons.folder_open, size: 18),
          label: const Text('Open data folder'),
        ),
      ],
    );
    final preview = section(
      context,
      Icons.preview_outlined,
      'Preview the check-in popup',
      'Shows the popup now. Skipping it schedules the next check-in '
          'one interval from now.',
      children: [previewRow(context)],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= twoColumnWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Preferences',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 8),
            if (wide)
              Row(
                key: const ValueKey('preferences-two-columns'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    key: const ValueKey('preferences-left'),
                    child: Column(children: [checkIns, appearance]),
                  ),
                  const SizedBox(width: columnGap),
                  Expanded(
                    key: const ValueKey('preferences-right'),
                    child: Column(children: [startup, data, preview]),
                  ),
                ],
              )
            else ...[
              checkIns,
              appearance,
              startup,
              data,
              preview,
            ],
            const SizedBox(height: 24),
            Text(
              'FocusTrack 1.3.0  •  Windows  •  Offline',
              style: body(12, color: p.muted),
            ),
          ],
        );
      },
    );
  }

  /// The live miniature beside the "Preview check-in" button; stacked when
  /// narrow.
  Widget previewRow(BuildContext context) {
    final button = OutlinedButton.icon(
      onPressed: model.busy ? null : model.showPrompt,
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      label: const Text('Preview check-in'),
    );
    final note = Text(
      'This is how the popup looks right now, with today’s open tasks as '
      'shortcuts.',
      style: body(14, color: context.palette.muted),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 520) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PopupPreview(model: model),
              const SizedBox(height: 16),
              note,
              const SizedBox(height: 12),
              button,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PopupPreview(model: model),
            const SizedBox(width: 24),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [note, const SizedBox(height: 16), button],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget intervalSettings(BuildContext context) {
    final p = context.palette;
    const presets = [
      (10, Icons.bolt_rounded),
      (30, Icons.timelapse_rounded),
      (45, Icons.hourglass_bottom_rounded),
      (60, Icons.schedule_rounded),
    ];
    final current = model.store.intervalMinutes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = 12.0;
            final columns = constraints.maxWidth >= 600 ? 4 : 2;
            final width =
                (constraints.maxWidth - gap * (columns - 1)) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final (minutes, icon) in presets)
                  SizedBox(
                    width: width,
                    child: presetCard(context, minutes, icon, current),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        Text(
          'Custom interval (minutes)',
          style: body(14, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final field = SizedBox(
              width: constraints.maxWidth < 410 ? constraints.maxWidth : 200,
              height: 48,
              child: TextField(
                key: const ValueKey('custom-interval'),
                controller: model.customInterval,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  hintText: 'e.g. 20',
                  suffixText: 'min',
                ),
              ),
            );
            final apply = SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: model.busy ? null : model.applyCustomInterval,
                child: const Text('Apply interval'),
              ),
            );
            return Wrap(spacing: 12, runSpacing: 12, children: [field, apply]);
          },
        ),
        const SizedBox(height: 8),
        Text(
          model.intervalError ??
              'Whole minutes, 1–1440. Presets save right away; a custom '
                  'value saves when you apply it. Either way the next '
                  'check-in counts from then.',
          style: body(
            12,
            color: model.intervalError == null ? p.muted : p.errorRed,
          ),
        ),
      ],
    );
  }

  /// Selectable preset card: icon, interval and how many check-ins it gives
  /// in an 8-hour day. Clicking the selected card re-applies it, which
  /// restarts the countdown like any preset.
  Widget presetCard(
    BuildContext context,
    int minutes,
    IconData icon,
    int current,
  ) => optionCard(
    context,
    selected: minutes == current,
    icon: icon,
    title: minutes == 60 ? '1 hour' : '$minutes min',
    detail: 'about ${checkInsPerDay(minutes)} check-ins in an 8-hour day',
    onTap: model.busy ? null : () => model.updateInterval(minutes),
  );

  /// Light / Dark / System default cards in the preset-card style, each with
  /// a two-tone swatch of its palette. Three across when there is room,
  /// otherwise one per line. Selecting one saves and applies it at once.
  Widget appearanceSettings(BuildContext context) {
    const light = FocusPalette.light;
    const dark = FocusPalette.dark;
    final options = [
      (
        ThemeChoice.light,
        Icons.light_mode_outlined,
        'Light',
        'Always light',
        (light.surface, light.ink),
      ),
      (
        ThemeChoice.dark,
        Icons.dark_mode_outlined,
        'Dark',
        'Always dark',
        (dark.surface, dark.ink),
      ),
      (
        ThemeChoice.system,
        Icons.brightness_auto_outlined,
        'System default',
        'Follows Windows',
        (light.surface, dark.surface),
      ),
    ];
    final current = model.themeChoice;
    final cards = [
      for (final (choice, icon, title, detail, colors) in options)
        optionCard(
          context,
          key: ValueKey('theme-${choice.name}'),
          selected: choice == current,
          icon: icon,
          title: title,
          detail: detail,
          swatch: colors,
          onTap: model.busy
              ? null
              : () {
                  if (choice != model.themeChoice) {
                    model.setThemeMode(choice);
                  }
                },
        ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        if (constraints.maxWidth < 400) {
          return Column(
            children: [
              for (final (i, card) in cards.indexed) ...[
                if (i > 0) const SizedBox(height: gap),
                card,
              ],
            ],
          );
        }
        // Equal heights even when a title wraps at larger text sizes.
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (i, card) in cards.indexed) ...[
                if (i > 0) const SizedBox(width: gap),
                Expanded(child: card),
              ],
            ],
          ),
        );
      },
    );
  }

  /// Shared selectable card (presets and Appearance): icon, optional two-tone
  /// swatch, title and detail; selected = 2px ink border, tonal fill and a
  /// check icon. Keyboard focus and hover are drawn by [OptionCard] itself.
  Widget optionCard(
    BuildContext context, {
    Key? key,
    required bool selected,
    required IconData icon,
    required String title,
    required String detail,
    required VoidCallback? onTap,
    (Color, Color)? swatch,
  }) => OptionCard(
    key: key,
    selected: selected,
    icon: icon,
    title: title,
    detail: detail,
    onTap: onTap,
    swatch: swatch,
  );
}

/// Selectable card with its own focus and hover states. The InkWell overlay
/// would sit under the opaque card fill, so focus is drawn as a border:
/// unselected 1px rule -> 2px ink when focused, selected 2px ink -> 3px ink,
/// plus a 2px ink ring 4px outside the card (ink is >= 13:1 against the card
/// and page in both themes). Padding shrinks by the extra border width so the
/// content never shifts. Disabled (onTap null, e.g. busy): dimmed and
/// reported as disabled to assistive technology.
class OptionCard extends StatefulWidget {
  const OptionCard({
    super.key,
    required this.selected,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.swatch,
  });
  final bool selected;
  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? onTap;
  final (Color, Color)? swatch;

  @override
  State<OptionCard> createState() => _OptionCardState();
}

class _OptionCardState extends State<OptionCard> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final selected = widget.selected;
    final enabled = widget.onTap != null;
    final focused = _focused && enabled;
    final hovered = _hovered && enabled;
    final borderWidth = selected
        ? (focused ? 3.0 : 2.0)
        : (focused ? 2.0 : 1.0);
    final borderColor = selected || focused
        ? p.ink
        : hovered
        ? p.muted
        : p.rule;
    final base = selected ? p.ink.withValues(alpha: .06) : p.surface;
    final fill = hovered
        ? Color.alphaBlend(p.ink.withValues(alpha: .05), base)
        : base;
    final card = AnimatedContainer(
      key: const ValueKey('option-card-box'),
      duration: motion(context, 180),
      constraints: const BoxConstraints(minHeight: 44),
      // Border + padding is always 15px: selecting or focusing never shifts
      // the content.
      padding: EdgeInsets.all(15 - borderWidth),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.icon, size: 20, color: selected ? p.ink : p.muted),
              if (widget.swatch != null) ...[
                const SizedBox(width: 8),
                _swatch(p, widget.swatch!),
              ],
              const Spacer(),
              AnimatedOpacity(
                duration: motion(context, 180),
                opacity: selected ? 1 : 0,
                child: Icon(Icons.check_circle_rounded, size: 18, color: p.ink),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(widget.title, style: display(20)),
          Text(widget.detail, style: body(12, color: p.muted)),
        ],
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : .55,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onTap,
                focusColor: Colors.transparent,
                hoverColor: Colors.transparent,
                onFocusChange: (value) => setState(() => _focused = value),
                onHover: (value) => setState(() => _hovered = value),
                child: card,
              ),
            ),
            if (focused)
              Positioned(
                left: -4,
                top: -4,
                right: -4,
                bottom: -4,
                child: IgnorePointer(
                  child: DecoratedBox(
                    key: const ValueKey('option-card-focus-ring'),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.ink, width: 2),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Small two-tone chip: the option's page colour beside its text colour.
Widget _swatch(FocusPalette p, (Color, Color) colors) => Container(
  width: 28,
  height: 16,
  decoration: BoxDecoration(
    border: Border.all(color: p.rule),
    borderRadius: BorderRadius.circular(4),
  ),
  clipBehavior: Clip.antiAlias,
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(child: ColoredBox(color: colors.$1)),
      Expanded(child: ColoredBox(color: colors.$2)),
    ],
  ),
);
