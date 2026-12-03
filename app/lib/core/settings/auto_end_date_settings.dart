import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';

final _log = Logger('AutoEndDate');

const autoEndOnSundayKey = 'dates.autoEndOnSunday';

/// Whether a start date set on the task page sets an empty end date too,
/// where nothing was picked on this device yet.
const autoEndOnSundayByDefault = true;

/// This fork (#65): whether setting a task's start date on the task page,
/// while the task has no end date, ends it on the Sunday after the start
/// at 23:59, as an offer of the week ends. Device-wide.
final autoEndOnSundayProvider = AsyncNotifierProvider<AutoEndOnSunday, bool>(
  AutoEndOnSunday.new,
);

class AutoEndOnSunday extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final stored = await ref
        .watch(preferencesStoreProvider)
        .getString(autoEndOnSundayKey);
    return switch (stored) {
      'true' => true,
      'false' => false,
      _ => autoEndOnSundayByDefault,
    };
  }

  Future<void> set({required bool enabled}) async {
    state = AsyncData(enabled);
    try {
      await ref
          .read(preferencesStoreProvider)
          .setString(autoEndOnSundayKey, '$enabled');
    } on Object catch (error) {
      _log.warning('Could not store the end date choice: ${error.runtimeType}');
    }
  }
}

/// This fork: whether the task page ends a new start on a Sunday, as
/// [autoEndOnSundayProvider] says. Upstream's tests switch it off.
final autoEndOnSundayInEffectProvider = Provider<bool>(
  (ref) => ref.watch(autoEndOnSundayProvider).value ?? autoEndOnSundayByDefault,
);

/// The Sunday after [start]'s day at 23:59, in [start]'s local time: the
/// same week's for Monday to Saturday, the next week's for a Sunday.
DateTime sundayAfter(DateTime start) {
  final local = start.toLocal();
  // Monday is 1, Sunday 7.
  final days = local.weekday == DateTime.sunday
      ? 7
      : DateTime.sunday - local.weekday;
  // The calendar day, not 24-hour steps, so a clock change between them
  // keeps 23:59.
  return DateTime(local.year, local.month, local.day + days, 23, 59);
}
