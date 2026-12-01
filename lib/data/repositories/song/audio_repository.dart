import 'dart:io';
import 'dart:typed_data';

import 'package:meta/meta.dart';
import 'package:musbx/data/services/musbx_api/client.dart';
import 'package:musbx/data/services/musbx_api_service.dart';
import 'package:musbx/data/services/song_cache.dart';
import 'package:musbx/domain/models/song.dart';
import 'package:musbx/utils/result.dart';

/// Turns a song's [AudioReference] into audio the engine can play.
///
/// A file is played where it is. A URL or raw bytes end up as one file in the
/// cache, so a song is only ever fetched once.
class AudioRepository {
  AudioRepository({
    required MusbxApiService musbxApi,
    required SongCache songCache,
  }) : _musbxApi = musbxApi,
       _songCache = songCache;

  final SongCache _songCache;
  final MusbxApiService _musbxApi;

  /// The file holding [song]'s audio, fetched first unless it is already there.
  @useResult
  Future<Result<File>> resolve(Song song) async {
    try {
      return Result.ok(switch (song.audio) {
        FileAudio(:final file) => await _existing(file),
        UrlAudio(:final url) => await _download(song, url),
        BytesAudio(:final bytes) => await _write(song, bytes),
      });
    } catch (e, s) {
      return Result.failed(e, s);
    }
  }

  Future<File> _existing(File file) async {
    if (!await file.exists()) {
      throw FileSystemException("File doesn't exist", file.path);
    }
    return file;
  }

  Future<File> _download(Song song, Uri url) {
    return _songCache.audio(song).ensure((scratch) async {
      final MusbxApiClient client = await _musbxApi.client();
      final FileHandle handle = await client.uploadYtdlp(url, fileType: "mp3");
      await client.download(handle, scratch);
    });
  }

  Future<File> _write(Song song, Uint8List? bytes) {
    return _songCache.audio(song).ensure((scratch) async {
      if (bytes == null) {
        throw Exception(
          "[AUDIO] No bytes provided when constructing the BytesAudio, and the audio was not found in cache",
        );
      }
      await scratch.writeAsBytes(bytes);
    });
  }
}
