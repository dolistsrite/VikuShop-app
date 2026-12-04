import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork (#17): a project's "12 open" and its count in the lists of
/// projects leave out the subtasks nested below its tasks, the offers of a
/// shopping list, and count what the list shows at its top level.
/// On in the app; the upstream tests switch it off
/// (test/helpers/pump_app.dart, appOverrides), as they count every task.
final topLevelCountsProvider = Provider<bool>((_) => true);
