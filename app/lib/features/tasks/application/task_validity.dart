import 'package:vikunja_domain/vikunja_domain.dart';

/// This fork: whether [task] starts only after [now], as an offer that is
/// not valid yet. Without a start date it has started. One rule for the
/// lists' "Start date reached" and the label lists' "Valid today".
bool startsAfter(Task task, DateTime now) =>
    task.startDate?.isAfter(now) ?? false;
