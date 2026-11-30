import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/theme/theme_providers.dart';
import 'package:vikunja_mobile/core/platform/app_language_settings.dart';
import 'package:vikunja_mobile/core/settings/appearance_settings.dart';
import 'package:vikunja_mobile/core/settings/new_task_layout_settings.dart';
import 'package:vikunja_mobile/core/settings/photo_size_settings.dart';
import 'package:vikunja_mobile/core/settings/project_controls_settings.dart';
import 'package:vikunja_mobile/core/settings/start_screen_settings.dart';
import 'package:vikunja_mobile/core/settings/subtask_display_settings.dart';
import 'package:vikunja_mobile/core/settings/task_detail_layout_settings.dart';
import 'package:vikunja_mobile/features/account_settings/presentation/account_settings_rows.dart';
import 'package:vikunja_mobile/features/common/presentation/option_sheet.dart';
import 'package:vikunja_mobile/features/common/presentation/settings_section.dart';

final _log = Logger('AppearanceSection');

/// The settings of this device, the same for every account and for guests:
/// the theme, the choice between the system's colours and the brand blue
/// where the system has a palette (Android 12 and later), the screen the
/// app starts on, and the way to the system's language page for the app
/// (Android 13 and later, iOS).
class AppearanceSection extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = ref.watch(systemColorsProvider).value != null;
    final language =
        ref.watch(appLanguageSettingsAvailableProvider).value ?? false;
    final l10n = context.l10n;
    final enabled = ref.watch(useSystemColorsProvider).value ?? false;
    return SettingsSection(
      title: l10n.appearanceHeading,
      children: [
        const _ThemeRow(),
        if (palette)
          SwitchListTile.adaptive(
            secondary: const Icon(Icons.palette_outlined),
            title: Text(l10n.appearanceSystemColors),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appearanceSystemColorsSubtitle),
                SettingHelpText(l10n.appearanceOnThisDevice),
              ],
            ),
            value: enabled,
            onChanged: (value) => unawaited(
              ref.read(useSystemColorsProvider.notifier).set(enabled: value),
            ),
          ),
        const _StartScreenTile(),
        const _SubtaskDisplayTile(),
        const _ShrinkPhotosTile(),
        const _CompactNewTaskTile(),
        const _FullHeightTaskDetailTile(),
        const _CompactViewControlsTile(),
        if (language) const _AppLanguageTile(),
      ],
    );
  }
}

/// Light, dark or the system's, side by side; a pick applies at once.
class _ThemeRow extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final value = ref.watch(themeModeProvider);
    void pick(ThemeMode mode) {
      if (mode != value) {
        unawaited(ref.read(themeChoiceProvider.notifier).set(mode));
      }
    }

    final segments = [
      (ThemeMode.light, Icons.light_mode_outlined),
      (ThemeMode.dark, Icons.dark_mode_outlined),
      (ThemeMode.system, Icons.brightness_auto_outlined),
    ];
    final control = switch (theme.platform) {
      TargetPlatform.iOS || TargetPlatform.macOS => SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<ThemeMode>(
          groupValue: value,
          onValueChanged: (mode) {
            if (mode != null) pick(mode);
          },
          children: {
            for (final (mode, _) in segments)
              mode: Text(_themeLabel(l10n, mode), textAlign: TextAlign.center),
          },
        ),
      ),
      _ => LayoutBuilder(
        builder: (context, constraints) {
          // The icons go first when the labels would have to wrap.
          final labelStyle = theme.textTheme.labelLarge;
          final scaler = MediaQuery.textScalerOf(context);
          final widestLabel = segments
              .map((segment) {
                final painter = TextPainter(
                  text: TextSpan(
                    text: _themeLabel(l10n, segment.$1),
                    style: labelStyle,
                  ),
                  textDirection: Directionality.of(context),
                  textScaler: scaler,
                  maxLines: 1,
                )..layout();
                final width = painter.width;
                painter.dispose();
                return width;
              })
              .reduce(math.max);
          const iconAndPadding = 12 + 18 + 8 + 16;
          final withIcons =
              constraints.maxWidth / segments.length >=
              widestLabel + iconAndPadding + 2;
          return SegmentedButton<ThemeMode>(
            segments: [
              for (final (mode, icon) in segments)
                ButtonSegment(
                  value: mode,
                  icon: withIcons ? Icon(icon) : null,
                  label: Text(_themeLabel(l10n, mode)),
                ),
            ],
            selected: {value},
            // The check takes the icon's place; the fill alone is too
            // faint a sign of the choice.
            showSelectedIcon: withIcons,
            expandedInsets: EdgeInsets.zero,
            onSelectionChanged: (selected) => pick(selected.single),
          );
        },
      ),
    };
    return Semantics(
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SettingsBlock(
            icon: Icons.contrast,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.appearanceTheme, style: theme.textTheme.bodyLarge),
                SettingHelpText(l10n.appearanceOnThisDevice),
              ],
            ),
          ),
          // Across the whole width, below the icon too: inset like the
          // title, a segment has no room for its icon and the check.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: control,
          ),
        ],
      ),
    );
  }
}

/// Where a list view shows subtasks, picked from a sheet.
class _SubtaskDisplayTile extends ConsumerWidget {
  const new();

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    SubtaskDisplay current,
  ) async {
    final l10n = context.l10n;
    final picked = await showOptionSheet<SubtaskDisplay>(
      context,
      title: l10n.subtaskDisplayTitle,
      options: [
        for (final display in SubtaskDisplay.values)
          SheetOption(
            value: display,
            label: _subtaskDisplayLabel(l10n, display),
            selected: display == current,
          ),
      ],
    );
    if (picked == null || picked == current) return;
    await ref.read(subtaskDisplayChoiceProvider.notifier).set(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current =
        ref.watch(subtaskDisplayChoiceProvider).value ?? SubtaskDisplay.list;
    return ListTile(
      leading: const Icon(Icons.checklist),
      title: Text(l10n.subtaskDisplayTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_subtaskDisplayLabel(l10n, current)),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      onTap: () => unawaited(_choose(context, ref, current)),
    );
  }
}

String _subtaskDisplayLabel(AppLocalizations l10n, SubtaskDisplay display) =>
    switch (display) {
      SubtaskDisplay.list => l10n.subtaskDisplayList,
      SubtaskDisplay.detail => l10n.subtaskDisplayDetail,
    };

/// Whether photos shrink before they are attached.
class _ShrinkPhotosTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final enabled =
        ref.watch(shrinkPhotosProvider).value ?? shrinkPhotosByDefault;
    return SwitchListTile(
      secondary: const Icon(Icons.photo_size_select_large),
      title: Text(l10n.shrinkPhotosTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.shrinkPhotosSubtitle(shrunkPhotoMaxSide.round())),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      value: enabled,
      onChanged: (value) => unawaited(
        ref.read(shrinkPhotosProvider.notifier).set(enabled: value),
      ),
    );
  }
}

/// Whether the new task sheet puts its dates and priority in one row.
class _CompactNewTaskTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final enabled =
        ref.watch(compactNewTaskProvider).value ?? compactNewTaskByDefault;
    return SwitchListTile(
      secondary: const Icon(Icons.view_week_outlined),
      title: Text(l10n.compactNewTaskTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.compactNewTaskSubtitle),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      value: enabled,
      onChanged: (value) => unawaited(
        ref.read(compactNewTaskProvider.notifier).set(enabled: value),
      ),
    );
  }
}

/// Whether a task's details open at full height.
class _FullHeightTaskDetailTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final enabled =
        ref.watch(fullHeightTaskDetailProvider).value ??
        fullHeightTaskDetailByDefault;
    return SwitchListTile(
      secondary: const Icon(Icons.vertical_align_top),
      title: Text(l10n.fullHeightTaskDetailTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.fullHeightTaskDetailSubtitle),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      value: enabled,
      onChanged: (value) => unawaited(
        ref.read(fullHeightTaskDetailProvider.notifier).set(enabled: value),
      ),
    );
  }
}

/// Whether a project's views are a chip instead of tabs.
class _CompactViewControlsTile extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final enabled =
        ref.watch(compactViewControlsProvider).value ??
        compactViewControlsByDefault;
    return SwitchListTile(
      secondary: const Icon(Icons.view_carousel_outlined),
      title: Text(l10n.compactViewControlsTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.compactViewControlsSubtitle),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      value: enabled,
      onChanged: (value) => unawaited(
        ref.read(compactViewControlsProvider.notifier).set(enabled: value),
      ),
    );
  }
}

String _themeLabel(AppLocalizations l10n, ThemeMode mode) => switch (mode) {
  ThemeMode.light => l10n.appearanceThemeLight,
  ThemeMode.system => l10n.appearanceThemeSystem,
  ThemeMode.dark => l10n.appearanceThemeDark,
};

/// The screen the app opens on, picked from a sheet.
class _StartScreenTile extends ConsumerWidget {
  const new();

  Future<void> _choose(
    BuildContext context,
    WidgetRef ref,
    StartScreen current,
  ) async {
    final l10n = context.l10n;
    final picked = await showOptionSheet<StartScreen>(
      context,
      title: l10n.startScreenTitle,
      options: [
        for (final screen in StartScreen.values)
          SheetOption(
            value: screen,
            label: _startScreenLabel(l10n, screen),
            selected: screen == current,
          ),
      ],
    );
    if (picked == null || picked == current) return;
    await ref.read(startScreenChoiceProvider.notifier).set(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final current =
        ref.watch(startScreenChoiceProvider).value ?? StartScreen.overview;
    return ListTile(
      leading: const Icon(Icons.start),
      title: Text(l10n.startScreenTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_startScreenLabel(l10n, current)),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      onTap: () => unawaited(_choose(context, ref, current)),
    );
  }
}

String _startScreenLabel(AppLocalizations l10n, StartScreen screen) =>
    switch (screen) {
      StartScreen.overview => l10n.tabOverview,
      StartScreen.upcoming => l10n.tabUpcoming,
      StartScreen.projects => l10n.tabProjects,
      StartScreen.lastList => l10n.startScreenLastList,
    };

class _AppLanguageTile extends ConsumerWidget {
  const new();

  Future<void> _open(WidgetRef ref) async {
    try {
      final opened = await ref.read(appLanguageSettingsProvider).open();
      if (!opened) _log.info('The app language settings did not open');
    } on Object catch (error) {
      _log.warning(
        'Could not open the app language settings: ${error.runtimeType}',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return ListTile(
      leading: const Icon(Icons.language),
      title: Text(l10n.appLanguageTitle),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.appLanguageName),
          SettingHelpText(l10n.appearanceOnThisDevice),
        ],
      ),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => unawaited(_open(ref)),
    );
  }
}
