/// This fork (#104, #105): whether any notification can carry a Done action.
/// Only those of reminders and due dates do (activity notifications have
/// none), and this fork hides reminders and, for date-only dates, the due
/// instant. [reminders] and [dueDates] are an account's switches; without
/// them (the device-wide privacy page) both count as on.
bool doneNotificationsPossible({
  required bool remindersHidden,
  required bool dateOnly,
  bool reminders = true,
  bool dueDates = true,
}) => (reminders && !remindersHidden) || (dueDates && !dateOnly);
