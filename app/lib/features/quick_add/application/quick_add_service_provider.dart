import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/core/repositories/repository_providers.dart';
import 'package:vikunja_mobile/core/settings/date_only_settings.dart';
import 'package:vikunja_mobile/core/settings/plain_new_label.dart';
import 'package:vikunja_mobile/core/settings/quick_add_start_date.dart';
import 'package:vikunja_mobile/core/settings/reminders_hidden.dart';
import 'package:vikunja_mobile/core/settings/repeats_hidden.dart';
import 'package:vikunja_mobile/core/settings/user_settings_providers.dart';
import 'package:vikunja_mobile/core/time/clock_provider.dart';
import 'package:vikunja_mobile/features/projects/application/projects_provider.dart';
import 'package:vikunja_mobile/features/quick_add/application/known_users_provider.dart';
import 'package:vikunja_mobile/features/quick_add/application/local_quick_add_service.dart';
import 'package:vikunja_mobile/features/quick_add/application/quick_add_grammar.dart';
import 'package:vikunja_mobile/features/quick_add/application/quick_add_lines.dart';
import 'package:vikunja_mobile/features/quick_add/application/quick_add_plan.dart';
import 'package:vikunja_mobile/features/tasks/application/label_providers.dart';
import 'package:vikunja_mobile/features/tasks/application/one_subtask_level.dart';

part 'quick_add_service_provider.g.dart';

/// The active account's quick add; null while nobody is signed in. Rebuilt
/// whenever the projects, labels, known people or settings it plans with
/// change, so a watcher plans again.
@riverpod
QuickAddService? quickAddService(Ref ref) {
  final tasks = ref.watch(taskRepositoryProvider);
  final labels = ref.watch(labelRepositoryProvider);
  final users = ref.watch(userRepositoryProvider);
  if (tasks == null || labels == null || users == null) return null;
  // Right after an account switch the lists still hold the previous
  // account's rows; its ids must not reach the new account's repositories.
  T? current<T>(ProviderListenable<AsyncValue<T>> provider) =>
      ref.watch(provider).unwrapPrevious().value;
  return LocalQuickAddService(
    snapshot: QuickAddSnapshot(
      projects: current(projectsProvider) ?? const [],
      labels: current(allLabelsProvider) ?? const [],
      knownUsers: current(knownUsersProvider) ?? const [],
      settings: current(userSettingsProvider) ?? const UserSettings(),
    ),
    tasks: tasks,
    labels: labels,
    users: users,
    now: ref.watch(clockProvider),
    guest: ref.watch(activeAccountIsGuestProvider),
    // This fork (#104): due dates of the day's end.
    dateOnly: ref.watch(dateOnlyInEffectProvider),
    // This fork (#105): no default reminders.
    remindersHidden: ref.watch(remindersHiddenProvider),
    // This fork (#143): a date alone is the start date.
    startDates: ref.watch(quickAddStartDateProvider),
    // This fork (#109): a new label's colour comes from its title.
    titleLabelColors: ref.watch(plainNewLabelProvider),
    // This fork: one level of subtasks, also from indented lines.
    // This fork (#108): no repeat phrases while repeats are hidden.
    grammar: switch ((
      ref.watch(oneSubtaskLevelProvider),
      ref.watch(repeatsHiddenProvider),
    )) {
      (true, true) => const QuickAddGrammar(
        subtasks: parseSubtasksOneLevel,
        parse: parseTaskTextWithoutRepeats,
      ),
      (true, false) => const QuickAddGrammar(subtasks: parseSubtasksOneLevel),
      (false, true) => const QuickAddGrammar(
        parse: parseTaskTextWithoutRepeats,
      ),
      (false, false) => const QuickAddGrammar(),
    },
  );
}
