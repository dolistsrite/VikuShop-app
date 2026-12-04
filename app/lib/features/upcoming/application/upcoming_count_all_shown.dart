import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork: Upcoming's subtitle counts every open task the screen lists,
/// the overdue and the undated ones too, not only those due inside the
/// range, so that it never says "nothing open" above tasks. On in the app;
/// the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides), as they count the range only.
final upcomingCountAllShownProvider = Provider<bool>((_) => true);
