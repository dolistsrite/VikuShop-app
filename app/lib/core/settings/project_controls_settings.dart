import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork: a project's screen shows its views as a "Views" chip at the
/// end of the chips above the tasks instead of as tabs, and the sort chip
/// says "Sort" instead of the current sort. On in the app; the upstream
/// tests switch it off (test/helpers/pump_app.dart, appOverrides).
final compactViewControlsProvider = Provider<bool>((_) => true);
