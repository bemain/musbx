import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:musbx/data/repositories/song/song_repository.dart';
import 'package:musbx/data/services/file_cache_service.dart';
import 'package:musbx/data/services/song_cache.dart';
import 'package:musbx/domain/models/online_track.dart';
import 'package:musbx/domain/models/song.dart';
import 'package:musbx/utils/result.dart';

import '../../../helpers/fixtures.dart';

void main() {
  late FileCacheService fileCache;
  late SongRepository songs;
  final a = urlSong("a");
  final b = urlSong("b");

  setUp(() async {
    fileCache = await createTempFileCache();
    songs = await SongRepository.create(fileCache: fileCache);
  });

  test("an empty library is seeded with the demo song", () {
    expect(songs.getAll(), [demoSong]);
  });

  test("songs are ordered by when they were last played", () async {
    await songs.add(a).then((r) => r.asOk);
    await songs.add(b).then((r) => r.asOk);
    expect(songs.getAll(), [b, a, demoSong]);
    expect(songs.getAll(order: GetOrder.ascending), [demoSong, a, b]);
  });

  test("adding a song again moves it to the top", () async {
    await songs.add(a).then((r) => r.asOk);
    await songs.add(b).then((r) => r.asOk);
    await songs.add(a).then((r) => r.asOk);
    expect(songs.getAll(), [a, b, demoSong]);
  });

  test("the library survives a restart", () async {
    await songs.add(a).then((r) => r.asOk);
    await songs.add(b).then((r) => r.asOk);

    final reopened = await SongRepository.create(fileCache: fileCache);
    expect(reopened.getAll(), [b, a, demoSong]);
    expect(reopened.getById("a")?.title, a.title);
  });

  test("update replaces a song without moving it", () async {
    await songs.add(a).then((r) => r.asOk);
    await songs
        .update(demoSong.copyWith(title: "Renamed"))
        .then((r) => r.asOk);

    expect(songs.getAll(), [a, demoSong]);
    expect(songs.getById(demoSong.id)?.title, "Renamed");
  });

  test("remove takes the song out of the library", () async {
    await songs.add(a).then((r) => r.asOk);
    expect(await songs.remove(a), isA<Ok<void>>());
    expect(songs.getById("a"), isNull);
  });

  Future<File> pickedFile(String name, List<int> bytes) async {
    final dir = await Directory.systemTemp.createTemp("musbx_picked_");
    addTearDown(() => dir.delete(recursive: true));
    return File("${dir.path}/$name").writeAsBytes(bytes);
  }

  test("addFile titles the song after the file", () async {
    final file = await pickedFile("My Song.mp3", [1, 2, 3]);
    final song = (await songs.addFile(file)).asOk;
    expect(song.title, "My Song");

    final again = (await songs.addFile(file)).asOk;
    expect(again.id, song.id);
  });

  test(
    "a file song keeps its audio after the picked file is purged",
    () async {
      final file = await pickedFile("Purged.wav", [1, 2, 3]);
      final song = (await songs.addFile(file)).asOk;
      await file.delete();

      final kept = (songs.getById(song.id)!.audio as FileAudio).file;
      expect(
        kept.path,
        SongCache(
          fileCache: fileCache,
        ).importedAudio(song, extension: "wav").path,
      );
      expect(await kept.readAsBytes(), [1, 2, 3]);
    },
  );

  test(
    "a file song whose original is gone is rescued from the cache",
    () async {
      final song = Song(
        id: "gone",
        title: "Gone",
        audio: FileAudio(File("/does/not/exist.mp3")),
      );
      await SongCache(fileCache: fileCache).audio(song).writeBytes([4, 5]);

      final kept = (await songs.add(song)).asOk;
      expect(await (kept.audio as FileAudio).file.readAsBytes(), [4, 5]);
    },
  );

  test("adding a file song that is gone everywhere fails", () async {
    final song = Song(
      id: "lost",
      title: "Lost",
      audio: FileAudio(File("/does/not/exist.mp3")),
    );
    expect(await songs.add(song), isA<Failure<Song>>());
  });

  test("shared bytes are kept as a file", () async {
    final song = Song(
      id: "shared",
      title: "Shared",
      audio: BytesAudio(Uint8List.fromList([7, 8])),
    );

    final kept = (await songs.add(song)).asOk;
    expect(await (kept.audio as FileAudio).file.readAsBytes(), [7, 8]);
    expect(songs.getById("shared")!.audio, isA<FileAudio>());
  });

  test("songs from older versions are kept on startup", () async {
    final file = await pickedFile("Old.mp3", [9]);
    final old = Song(id: "old", title: "Old", audio: FileAudio(file));
    final playedAt = DateTime(2026);
    await seedLibrary(fileCache, {old: playedAt});

    songs = await SongRepository.create(fileCache: fileCache);
    await file.delete();

    final kept = (songs.getById("old")!.audio as FileAudio).file;
    expect(await kept.readAsBytes(), [9]);
    expect(songs.getWhere((_, at) => at == playedAt), [old]);
  });

  test("addTrack keeps the track's id and metadata", () async {
    final song = (await songs.addTrack(
      OnlineTrack(
        id: "sc-1",
        title: "Track",
        artist: "Someone",
        sourceUrl: Uri.parse("https://soundcloud.com/x"),
      ),
    )).asOk;

    expect(songs.getById("sc-1"), song);
    expect(song.artist, "Someone");
    expect(
      (song.audio as UrlAudio).url,
      Uri.parse("https://soundcloud.com/x"),
    );
  });

  test("getWhere sees when each song was played", () async {
    fileCache = await createTempFileCache();
    final now = DateTime.now();
    await seedLibrary(fileCache, {
      a: now.subtract(const Duration(days: 10)),
      b: now,
    });
    songs = await SongRepository.create(fileCache: fileCache);

    expect(
      songs.getWhere((_, playedAt) => now.difference(playedAt).inDays < 7),
      [b],
    );
  });

  test("unreadable entries are skipped", () async {
    fileCache = await createTempFileCache();
    await fileCache.persistent.file("songs/history.json").writeJson({
      DateTime(2026).toString(): a.toJson(),
      DateTime(2025).toString(): {"id": "broken"},
      "not a date": b.toJson(),
    });

    songs = await SongRepository.create(fileCache: fileCache);
    expect(songs.getAll(), [a]);
  });

  test("notifies listeners when the library changes", () async {
    var notifications = 0;
    songs.addListener(() => notifications++);
    await songs.add(a).then((r) => r.asOk);
    await songs.remove(a).then((r) => r.asOk);
    expect(notifications, 2);
  });
}
