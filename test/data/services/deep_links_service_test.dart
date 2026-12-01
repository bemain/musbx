import 'dart:async';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:musbx/data/services/deep_links_service.dart';
import 'package:musbx/domain/models/song.dart';

class MockAppLinks extends Mock implements AppLinks {}

void main() {
  group("enabled", () {
    late StreamController<Uri> links;
    late DeepLinksService deepLinks;

    setUp(() async {
      links = StreamController();
      addTearDown(links.close);
      final appLinks = MockAppLinks();
      when(() => appLinks.uriLinkStream).thenAnswer((_) => links.stream);

      deepLinks = DeepLinksService.createWith(appLinks);
      addTearDown(deepLinks.dispose);
    });

    Future<File> audioFile(String name, List<int> bytes) async {
      final dir = await Directory.systemTemp.createTemp("musbx_link_");
      addTearDown(() => dir.delete(recursive: true));
      return File("${dir.path}/$name").writeAsBytes(bytes);
    }

    test("a file becomes a song identified by its content", () async {
      final file = await audioFile("Bach - Prelude.mp3", [1, 2, 3]);
      links.add(Uri.file(file.path));

      final song = await deepLinks.songStream.first;

      expect(song.id, sha1.convert([1, 2, 3]).toString());
      expect(song.title, "Bach - Prelude");
      expect((song.audio as FileAudio).file.path, file.path);
    });

    test("the same audio is the same song however it arrives", () async {
      final file = await audioFile("a.mp3", [1, 2, 3]);
      links.add(Uri.file(file.path));
      links.add(Uri.dataFromBytes([1, 2, 3]));

      final songs = await deepLinks.songStream.take(2).toList();

      expect(songs.first.id, songs.last.id);
    });

    test("shared bytes are read immediately into a song", () async {
      links.add(Uri.dataFromBytes([1, 2, 3]));

      final song = await deepLinks.songStream.first;

      expect((song.audio as BytesAudio).bytes, [1, 2, 3]);
      expect(song.title, song.id);
    });

    test("links that name no song are ignored", () async {
      final file = await audioFile("a.mp3", [1]);
      links.add(Uri.parse("https://musbx.app/tools"));
      links.add(Uri.file(file.path));

      expect((await deepLinks.songStream.first).title, "a");
    });

    test("a song that arrives before anyone listens is kept", () async {
      final file = await audioFile("a.mp3", [1]);
      links.add(Uri.file(file.path));
      await pumpEventQueue();

      expect((await deepLinks.songStream.first).title, "a");
    });
  });

  test("dispose completes when nothing ever listened", () {
    final appLinks = MockAppLinks();
    when(() => appLinks.uriLinkStream).thenAnswer((_) => const Stream.empty());

    expect(DeepLinksService.createWith(appLinks).dispose(), completes);
  });

  test("disabled emits nothing", () async {
    final disabled = DeepLinksService.disabled();
    expect(disabled.isEnabled, isFalse);

    final isEmpty = disabled.songStream.isEmpty;
    await disabled.dispose();
    expect(await isEmpty, isTrue);
  });
}
