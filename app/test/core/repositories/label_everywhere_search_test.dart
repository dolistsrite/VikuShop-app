import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vikunja_domain/vikunja_domain.dart';
import 'package:vikunja_mobile/core/db/app_database.dart';
import 'package:vikunja_mobile/core/repositories/local/local_task_search.dart';
import 'package:vikunja_mobile/core/repositories/task_search.dart';
import 'package:vikunja_mobile/core/settings/label_everywhere.dart';

import '../../helpers/sample_data.dart';
import '../../helpers/test_database.dart';

// This fork (#103): `*Aldi` also shows the tasks with the label "Überall".
void main() {
  late AppDatabase db;
  const aldi = Label(id: 1, title: 'Aldi');
  const lidl = Label(id: 2, title: 'Lidl');
  const everywhere = Label(id: 3, title: 'Überall');
  const english = Label(id: 4, title: 'EVERYWHERE');
  const near = Label(id: 5, title: 'Überallhin');

  setUp(() async {
    db = testDatabase();
    await db.projectsDao.upsertAll([sampleProject(id: 1, title: 'Shop')]);
    await db.labelsDao.upsertAll([aldi, lidl, everywhere, english, near]);
    await db.tasksDao.upsertAll([
      sampleTask(id: 1, title: 'Milk', labels: [aldi]),
      sampleTask(id: 2, title: 'Bread', labels: [lidl]),
      sampleTask(id: 3, title: 'Batteries', labels: [everywhere]),
      sampleTask(id: 4, title: 'Bags', labels: [english]),
      sampleTask(id: 5, title: 'Away', labels: [near]),
      sampleTask(id: 6, title: 'Plain'),
    ]);
  });

  Future<List<int>> ids(TaskSearch search, String query) async {
    final results = await search.watch(query).first;
    return [for (final task in results.tasks) task.id]..sort();
  }

  test(
    'a label search also finds the tasks of Überall and Everywhere',
    () async {
      final search = LocalTaskSearch(db, labelEverywhere: true);

      expect(await ids(search, '*Aldi'), [1, 3, 4]);
      expect(await ids(search, '*aldi'), [1, 3, 4]);
      expect(await ids(search, '*lidl'), [2, 3, 4]);
      // A typo with no label of its own finds nothing, Everywhere included.
      expect(await ids(search, '*zzz'), isEmpty);
      expect(await ids(search, '*Aldo'), isEmpty);
    },
  );

  test('the spelling Ueberall (no umlaut) counts as well', () async {
    await db.labelsDao.upsertAll([const Label(id: 6, title: 'Ueberall')]);
    await db.tasksDao.upsertAll([
      sampleTask(
        id: 7,
        title: 'Tape',
        labels: [const Label(id: 6, title: 'Ueberall')],
      ),
    ]);
    final search = LocalTaskSearch(db, labelEverywhere: true);

    expect(await ids(search, '*Aldi'), [1, 3, 4, 7]);
    expect(await ids(search, '*Aldo'), isEmpty);
    expect(await ids(search, '*ueberall'), [7]);
  });

  test('a search for the label itself is a normal one', () async {
    final search = LocalTaskSearch(db, labelEverywhere: true);

    expect(await ids(search, '*Überall'), [3, 5]);
    expect(await ids(search, '*überall'), [3, 5]);
    expect(await ids(search, '*everywhere'), [4]);
  });

  test('a plain search is not widened', () async {
    final search = LocalTaskSearch(db, labelEverywhere: true);

    expect(await ids(search, 'Milk'), [1]);
    expect(await ids(search, 'Aldi'), [1]);
  });

  test('with the switch off the search is the old one', () async {
    final search = LocalTaskSearch(db);

    expect(await ids(search, '*Aldi'), [1]);
    expect(await ids(search, '*zzz'), isEmpty);
  });

  test('the switch is on in the app', () {
    expect(ProviderContainer().read(labelEverywhereProvider), isTrue);
  });
}
