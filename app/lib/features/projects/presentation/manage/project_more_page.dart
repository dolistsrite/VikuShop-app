import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/app/l10n/l10n.dart';
import 'package:vikunja_mobile/app/layout/readable_app_bar.dart';
import 'package:vikunja_mobile/app/layout/readable_width.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/core/settings/user_settings_providers.dart';
import 'package:vikunja_mobile/core/text/project_titles.dart';
import 'package:vikunja_mobile/features/common/presentation/screen_title.dart';
import 'package:vikunja_mobile/features/common/presentation/section_card.dart';
import 'package:vikunja_mobile/features/projects/application/project_access.dart';
import 'package:vikunja_mobile/features/projects/application/project_tree.dart';
import 'package:vikunja_mobile/features/projects/application/projects_provider.dart';
import 'package:vikunja_mobile/features/projects/presentation/manage/project_actions.dart';

/// What the "More" page of a list offers (this fork), by the same rules as
/// the menu had for them: nothing for a guest; an archived project only
/// offers to unarchive it, which waits for its archived parent; the
/// user's default project cannot be archived and offers no Delete.
typedef ProjectMoreEntries = ({
  bool views,
  bool newSubproject,
  bool duplicate,
  bool archive,
  bool unarchive,
  bool delete,
});

ProjectMoreEntries projectMoreEntries({
  required ProjectAccess access,
  required bool guest,
  required bool archived,
  required bool isDefault,
}) => (
  views: !archived && !guest && access.canManageViews,
  newSubproject: !archived && !guest && access.canCreateChild,
  duplicate: !archived && !guest && access.canDuplicate,
  archive: !archived && !guest && access.canArchive,
  unarchive: archived && !guest && access.canArchive,
  delete: !archived && !guest && !isDefault && access.canDelete,
);

extension ProjectMoreEntriesAny on ProjectMoreEntries {
  bool get any =>
      views || newSubproject || duplicate || archive || unarchive || delete;
}

/// This fork: the rarer actions of a list, on a page of its own.
class ProjectMorePage extends ConsumerStatefulWidget {
  const new({required this.projectId, super.key});

  final int projectId;

  @override
  ConsumerState<ProjectMorePage> createState() => _ProjectMorePageState();
}

class _ProjectMorePageState extends ConsumerState<ProjectMorePage>
    with ProjectManagementActions<ProjectMorePage> {
  /// Like the menu's item it only says so in a snackbar; from here it then
  /// goes back to the list once the server took it (a cancelled question
  /// or a refusal keeps the page).
  Future<void> _setArchived(Project project, {required bool archived}) async {
    final done = await setProjectArchived(project, archived: archived);
    if (done && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final projects = ref.watch(projectsProvider).value ?? const <Project>[];
    final byId = {for (final project in projects) project.id: project};
    final project = byId[widget.projectId];
    final access = ref.watch(projectAccessProvider(widget.projectId));
    final guest = ref.watch(activeAccountIsGuestProvider);
    final defaultId = ref.watch(
      userSettingsProvider.select((s) => s.value?.defaultProjectId),
    );
    final archived = isArchivedInTree(widget.projectId, byId);
    final parentArchived =
        project != null &&
        project.parentProjectId != 0 &&
        isArchivedInTree(project.parentProjectId, byId);
    final isDefault = project?.id == defaultId;
    final entries = projectMoreEntries(
      access: access,
      guest: guest,
      archived: archived,
      isDefault: isDefault,
    );
    final others =
        entries.views ||
        entries.newSubproject ||
        entries.duplicate ||
        entries.archive ||
        entries.unarchive;
    final busy = managingProject;
    Widget tile(
      IconData icon,
      String label,
      VoidCallback onTap, {
      Color? color,
      String? hint,
      bool enabled = true,
    }) => ListTile(
      enabled: enabled && !busy,
      leading: Icon(icon, color: color ?? colors.onSurfaceVariant),
      title: Text(label, style: TextStyle(color: color)),
      subtitle: hint == null ? null : Text(hint),
      onTap: onTap,
    );
    return Scaffold(
      appBar: ReadableAppBar(
        maxWidth: ReadableWidth.form,
        title: ScreenTitle(
          project == null
              ? l10n.projectUnknownTitle
              : l10n.projectMoreTitleFork(project.displayTitle(l10n)),
        ),
      ),
      body: project == null || !entries.any
          ? const SizedBox.shrink()
          : ReadableWidth.builder(
              maxWidth: ReadableWidth.form,
              builder: (_, _, inset) => ListView(
                padding: EdgeInsets.fromLTRB(inset, 8, inset, 32),
                children: [
                  if (others)
                    SectionCard(
                      children: [
                        if (entries.views)
                          tile(
                            Icons.view_agenda_outlined,
                            l10n.projectViewsManage,
                            () => openProjectViews(project),
                          ),
                        if (entries.newSubproject)
                          tile(
                            Icons.create_new_folder_outlined,
                            l10n.projectNewSubproject,
                            () => unawaited(createSubproject(project)),
                          ),
                        if (entries.duplicate)
                          tile(
                            Icons.content_copy_outlined,
                            l10n.projectDuplicate,
                            () => unawaited(duplicateProject(project)),
                          ),
                        if (entries.archive)
                          tile(
                            Icons.archive_outlined,
                            l10n.projectArchive,
                            () => unawaited(
                              _setArchived(project, archived: true),
                            ),
                            enabled: !isDefault,
                            hint: isDefault
                                ? l10n.projectArchiveDefaultHint
                                : null,
                          ),
                        if (entries.unarchive)
                          tile(
                            Icons.unarchive_outlined,
                            l10n.projectUnarchive,
                            () => unawaited(
                              _setArchived(project, archived: false),
                            ),
                            enabled: !parentArchived,
                            hint: parentArchived
                                ? l10n.projectUnarchiveParentFirst
                                : null,
                          ),
                      ],
                    ),
                  // Delete on a card of its own, apart from the rest.
                  if (entries.delete) ...[
                    if (others) const SizedBox(height: 16),
                    SectionCard(
                      children: [
                        tile(
                          Icons.delete_outline,
                          l10n.projectDelete,
                          () => unawaited(deleteProject(project)),
                          color: colors.error,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
