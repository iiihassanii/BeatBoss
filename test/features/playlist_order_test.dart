import 'dart:io';

import 'package:beatboss/core/models/models.dart';
import 'package:beatboss/core/services/local_library_service.dart';
import 'package:beatboss/core/utils/hive/hive_provider.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final original in [
    ['b', 'c', 'a'],
    ['a', 'c', 'b'],
  ]) {
    test('P09 playlist order and distinct IDs survive restart from $original',
        () async {
      final root = await Directory.systemTemp.createTemp('beatboss-p09-');
      addTearDown(() async {
        await Hive.close();
        await root.delete(recursive: true);
      });

      // Stable legacy IDs avoid relying on millisecond-based creation times.
      Hive.init(root.path);
      final meta = await Hive.openBox('local_libraries_meta');
      final tracks = await Hive.openBox('local_library_tracks');
      for (final id in ['a', 'b', 'c']) {
        await meta.put(id, {'name': id.toUpperCase()});
        await tracks.put(id, <dynamic>[]);
      }
      final library = LocalLibraryService();
      await library.init();
      final first = Track(id: '2', title: 'Echo', artist: 'Demo');
      final second = Track(id: '1', title: 'Echo', artist: 'Demo');
      for (final track in [first, second, first]) {
        expect(await library.addTrackToLibrary('a', track), isTrue);
      }
      expect(await library.addTrackToLibrary('b', first), isTrue);

      await meta.put('__playlist_order__', original);
      final folder = await library.createFolderFromPlaylists('b', 'a');
      final atTarget = original.first == 'b' ? ['c', folder.id] : [folder.id, 'c'];
      expect(meta.get('__playlist_order__'), atTarget);
      await library.reorderFolderPlaylists(folder.id, 0, 2);
      final rows = library.getTopLevelPlaylistEntries();
      expect(rows, hasLength(2));
      final moved = rows.indexWhere((row) => row.isFolder);
      expect(moved, greaterThanOrEqualTo(0));
      await library.reorderTopLevelPlaylists(moved, moved == 0 ? 2 : 0);
      final expected = moved == 0 ? ['c', folder.id] : [folder.id, 'c'];
      library.dispose();
      await Hive.close();

      Hive.init(root.path);
      final restored = LocalLibraryService();
      addTearDown(restored.dispose);
      await restored.init();
      expect(
        restored.getTopLevelPlaylistEntries().map(
              (row) => row.folder?.id ?? row.playlist!.id,
            ),
        expected,
      );
      expect(restored.getFolders().single.playlistIds, ['b', 'a']);
      expect(restored.getLibraries().map((list) => list.id),
          unorderedEquals(['a', 'b', 'c']));
      expect(await restored.addTrackToLibrary('a', second), isTrue);
      expect(restored.getLibrary('a')!.trackCount, 2);
      expect(restored.getLibraryTracks('a').map((track) => track.id), ['2', '1']);
      expect(restored.getLibraryTracks('b').single.id, '2');
    });
  }

  test('P09 playlist folder expands in place with partial legacy ordering',
      () async {
    final root = await Directory.systemTemp.createTemp('beatboss-disband-');
    addTearDown(() async {
      await Hive.close();
      await root.delete(recursive: true);
    });

    Hive.init(root.path);
    final meta = await Hive.openBox('local_libraries_meta');
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f']) {
      await meta.put(id, {'name': id});
    }
    await meta.put('__playlist_folders__', [
      {
        'id': 'keep',
        'name': 'Keep',
        'playlistIds': ['a', 'b'],
      },
      {
        'id': 'expand',
        'name': 'Expand',
        'playlistIds': ['d', 'c', 'd', 'deleted'],
      },
    ]);
    await meta.put('__playlist_order__', ['f', 'f']);
    final library = LocalLibraryService();
    await library.init();
    List<String> rows(LocalLibraryService service) => service
        .getTopLevelPlaylistEntries()
        .map((row) => row.folder?.id ?? row.playlist!.id)
        .toList();
    expect(rows(library), ['f', 'keep', 'expand', 'e']);

    await library.disbandFolder('expand');
    final expected = ['f', 'keep', 'd', 'c', 'e'];
    expect(meta.get('__playlist_order__'), expected);
    expect(rows(library), expected);
    library.dispose();
    await Hive.close();

    Hive.init(root.path);
    final restored = LocalLibraryService();
    addTearDown(restored.dispose);
    await restored.init();
    expect(rows(restored), expected);
    expect(restored.getFolders().single.playlistIds, ['a', 'b']);
    expect(restored.getLibraries(), hasLength(6));
  });

  test('P09 playlist moves preserve one owner and drop empty folder rows',
      () async {
    final root = await Directory.systemTemp.createTemp('beatboss-move-');
    addTearDown(() async {
      await Hive.close();
      await root.delete(recursive: true);
    });
    Hive.init(root.path);
    final meta = await Hive.openBox('local_libraries_meta');
    for (final id in ['a', 'b', 'c', 'd', 'e']) {
      await meta.put(id, {'name': id});
    }
    await meta.put('__playlist_folders__', [
      {
        'id': 'source',
        'name': 'Source',
        'playlistIds': ['a'],
      },
      {
        'id': 'target',
        'name': 'Target',
        'coverPath': 'folder.png',
        'playlistIds': ['c', 'b'],
      },
    ]);
    await meta.put('__playlist_order__', ['e', 'source', 'target', 'd', 'd']);
    final library = LocalLibraryService();
    await library.init();
    var events = 0;
    library.addListener(() => events++);

    await library.movePlaylistToFolder('deleted', 'target');
    await library.movePlaylistToFolder('a', 'missing');
    expect(events, 0);
    await library.movePlaylistToFolder('a', 'target');
    expect(meta.get('__playlist_order__'), ['e', 'target', 'd']);
    await library.movePlaylistToFolder('d', 'target');
    await library.movePlaylistToFolder('a', 'target');
    expect(events, 2);
    expect(meta.get('__playlist_order__'), ['e', 'target']);
    library.dispose();
    await Hive.close();

    Hive.init(root.path);
    final restored = LocalLibraryService();
    addTearDown(restored.dispose);
    await restored.init();
    final folder = restored.getFolders().single;
    expect(folder.id, 'target');
    expect(folder.coverPath, 'folder.png');
    expect(folder.playlistIds, ['c', 'b', 'a', 'd']);
    final rows = restored.getTopLevelPlaylistEntries();
    expect(rows, hasLength(2));
    expect(rows.first.playlist!.id, 'e');
    expect(rows.last.folder!.id, 'target');
    expect(restored.getLibraries(), hasLength(5));
  });

  test('P09 playlist deletion clears stale rows and protects folder metadata',
      () async {
    final root = await Directory.systemTemp.createTemp('beatboss-delete-');
    addTearDown(() async {
      await Hive.close();
      await root.delete(recursive: true);
    });
    Hive.init(root.path);
    final meta = await Hive.openBox('local_libraries_meta');
    final tracks = await Hive.openBox('local_library_tracks');
    final shared = Track(id: 'shared', title: 'Echo', artist: 'Demo');
    for (final id in ['a', 'b', 'c', 'd']) {
      await meta.put(id, {'name': id});
      await tracks.put(id, [shared.toJson()]);
    }
    await meta.put('__playlist_folders__', [
      {
        'id': 'emptyAfterDelete',
        'name': 'One',
        'playlistIds': ['a', 'a'],
      },
      {
        'id': 'keep',
        'name': 'Two',
        'coverPath': 'custom.png',
        'playlistIds': ['b', 'c'],
      },
    ]);
    await meta.put('__playlist_order__', [
      'd', 'a', 'emptyAfterDelete', 'keep', 'a', 'emptyAfterDelete',
    ]);
    final library = LocalLibraryService();
    await library.init();
    var events = 0;
    library.addListener(() => events++);
    expect(await library.deleteLibrary('__playlist_order__'), isFalse);
    expect(await library.deleteLibrary('__playlist_folders__'), isFalse);
    expect(await library.deleteLibrary('a'), isTrue);
    expect(await library.deleteLibrary('a'), isFalse);
    expect(await library.deleteLibrary('b'), isTrue);
    expect(events, 2);
    expect(meta.get('__playlist_order__'), ['d', 'keep']);
    expect(tracks.containsKey('a'), isFalse);
    expect(tracks.containsKey('b'), isFalse);
    library.dispose();
    await Hive.close();

    Hive.init(root.path);
    final restored = LocalLibraryService();
    addTearDown(restored.dispose);
    await restored.init();
    final folder = restored.getFolders().single;
    expect(folder.playlistIds, ['c']);
    expect(folder.coverPath, 'custom.png');
    expect(restored.getLibraryTracks('c').single.id, 'shared');
    expect(restored.getLibraryTracks('d').single.id, 'shared');
    final rows = restored.getTopLevelPlaylistEntries();
    expect(rows.first.playlist!.id, 'd');
    expect(rows.last.folder!.id, 'keep');
  });

  test('P09 duplicate copies local records and artwork independently',
      () async {
    final root = await Directory.systemTemp.createTemp('beatboss-duplicate-');
    addTearDown(() async {
      await Hive.close();
      await root.delete(recursive: true);
    });
    Hive.init(root.path);
    final meta = await Hive.openBox('local_libraries_meta');
    final tracks = await Hive.openBox('local_library_tracks');
    await meta.put('source', {'name': 'Night', 'coverPath': 'night.png'});
    await meta.put('empty', {'name': 'Empty'});
    await meta.put('__playlist_folders__', [
      {'id': 'folder', 'name': 'Music', 'playlistIds': ['source']},
    ]);
    await meta.put('__playlist_order__', ['folder', 'empty']);
    await tracks.put('source', [
      for (final id in ['b', 'a'])
        {...Track(id: id, title: 'Echo', artist: 'Demo').toJson(),
          'futureField': id},
    ]);
    final library = LocalLibraryService();
    await library.init();
    var events = 0;
    library.addListener(() => events++);
    expect(await library.duplicateLibrary('missing', 'Copy'), isNull);
    expect(await library.duplicateLibrary('source', '  '), isNull);
    expect(events, 0);
    final copy = (await library.duplicateLibrary('source', '  Dawn  '))!;
    expect(events, 1);
    expect(copy.id, isNot('source'));
    expect(copy.name, 'Dawn');
    expect(copy.trackCount, 2);
    expect(meta.get('__playlist_order__'), ['folder', copy.id, 'empty']);
    expect(library.getFolders().single.playlistIds, ['source']);
    expect(tracks.get(copy.id).first['futureField'], 'b');
    expect(library.getLibraryTracks(copy.id).map((t) => t.id), ['b', 'a']);
    expect(library.getLibraryArtwork(copy.id), 'night.png');
    await library.removeTrackFromLibrary(copy.id, 'b');
    await library.setLibraryArtwork(copy.id, 'day.png');
    final empty = (await library.duplicateLibrary('empty', 'Silence'))!;
    expect(empty.trackCount, 0);
    expect(empty.id, isNot(copy.id));
    library.dispose();
    await Hive.close();

    Hive.init(root.path);
    final restored = LocalLibraryService();
    addTearDown(restored.dispose);
    await restored.init();
    expect(restored.getLibraryTracks('source').map((t) => t.id), ['b', 'a']);
    expect(restored.getLibraryTracks(copy.id).single.id, 'a');
    expect(restored.getLibraryArtwork('source'), 'night.png');
    expect(restored.getLibraryArtwork(copy.id), 'day.png');
    expect(restored.getLibrary(empty.id)!.trackCount, 0);
  });
}
