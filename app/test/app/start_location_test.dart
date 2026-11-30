import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_mobile/app/router/app_router.dart';
import 'package:vikunja_mobile/app/router/start_location.dart';
import 'package:vikunja_mobile/core/auth/auth_providers.dart';
import 'package:vikunja_mobile/core/repositories/list_preferences_providers.dart';
import 'package:vikunja_mobile/core/settings/start_screen_settings.dart';

import '../helpers/auth_fakes.dart';
import '../helpers/list_preferences_fakes.dart';

void main() {
  late MemoryPreferencesStore store;
  late FakeListPreferences lists;

  setUp(() {
    store = MemoryPreferencesStore();
    lists = FakeListPreferences();
  });

  ProviderContainer container({bool signedIn = true}) {
    final container = ProviderContainer(
      overrides: [
        preferencesStoreProvider.overrideWithValue(store),
        listPreferencesProvider.overrideWithValue(signedIn ? lists : null),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('starts on the overview until another screen is picked', () async {
    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.overview,
    );
  });

  test('a picked screen is stored on the device and leads there', () async {
    final first = container();
    await first
        .read(startScreenChoiceProvider.notifier)
        .set(StartScreen.projects);
    expect(store.values[startScreenKey], 'projects');

    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.projects,
    );
    store.values[startScreenKey] = 'upcoming';
    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.upcoming,
    );
  });

  test('the last list opens the project opened last, else the '
      'overview', () async {
    store.values[startScreenKey] = 'lastList';
    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.overview,
    );

    await lists.saveLastProject(7);
    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.project(7),
    );
    expect(
      await container(signedIn: false).read(startLocationProvider.future),
      AppRoutes.overview,
    );
  });

  test('an unknown stored value is the overview', () async {
    store.values[startScreenKey] = 'somewhere';
    expect(
      await container().read(startLocationProvider.future),
      AppRoutes.overview,
    );
  });
}
