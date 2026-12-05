import 'package:flutter_riverpod/flutter_riverpod.dart';

/// This fork: the menu of a list offers Edit, Share, Select tasks,
/// Complete expired, Favourite and Follow, and a last item "More …" that
/// opens a page of its own with Manage views, New subproject, Duplicate,
/// Archive and Delete; it has no Refresh (the list can be pulled). On in
/// the app; the upstream tests switch it off (test/helpers/pump_app.dart,
/// appOverrides), as their menus list upstream's items.
final projectMenuTightProvider = Provider<bool>((_) => true);
