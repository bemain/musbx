import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/models/media_command.dart';
import 'package:musbx/data/models/media_notification_state.dart';
import 'package:musbx/data/services/service.dart';

/// The default album art.
final Uri _defaultAlbumArt = Uri.parse(
  "https://bemain.github.io/musbx/assets/album_art/default.png",
);

/// The playback notification, and the transport controls on the lock screen.
///
/// Carries no playback state of its own: [update] pushes a snapshot out, and
/// [commands] reports what the user pressed for playback to act on.
///
/// Optional: [disabled] returns a service with no notification behind it, for a
/// platform that has none.
class MediaNotificationService extends OptionalService {
  MediaNotificationService._(this._handler) {
    _subscription = AudioService.notificationClicked.listen(
      (clicked) {
        if (clicked) _clicked.add(null);
      },
      onError: (Object error) => debugPrint(
        "[MEDIA NOTIFICATION] Audio service clicked encountered an error: $error",
      ),
    );
  }

  final MediaNotificationHandler? _handler;

  @override
  bool get isEnabled => _handler != null;

  /// Create the service, registering the notification with the platform.
  static Future<MediaNotificationService> create() async {
    // Initialize audio handler
    final h = await AudioService.init<MediaNotificationHandler>(
      builder: () => MediaNotificationHandler(),
      config: const AudioServiceConfig(
        androidNotificationChannelId: 'se.agardh.musbx.channel.songs',
        androidNotificationChannelName: 'Music playback',
        androidNotificationIcon: "drawable/ic_notification",
        notificationColor: Colors.white,
        fastForwardInterval: Duration(seconds: 10),
        rewindInterval: Duration(seconds: 10),
      ),
    );

    return MediaNotificationService._(h);
  }

  /// A service with no notification behind it.
  static MediaNotificationService disabled() =>
      MediaNotificationService._(null);

  late final StreamSubscription<bool> _subscription;

  final _clicked = StreamController<void>.broadcast();

  /// Fires when the user taps the notification itself rather than a control.
  Stream<void> get notificationClicked => _clicked.stream;

  /// What the user pressed on the notification or lock screen.
  ///
  /// Throws [ServiceDisabled] when this service is [disabled].
  Stream<MediaCommand> get commands {
    throwIfDisabled();
    return _handler!.commands;
  }

  /// Show [state] in the notification, or remove the notification when it is
  /// `null`.
  ///
  /// Throws [ServiceDisabled] when this service is [disabled].
  void update(MediaNotificationState? state) {
    throwIfDisabled();
    _handler!.update(state);
  }

  /// Stop listening for taps and close [notificationClicked] and [commands].
  Future<void> dispose() async {
    await _handler?.dispose();
    await _subscription.cancel();
    await _clicked.close();
  }
}

/// Translates between `audio_service` and [MediaCommand]s and
/// [MediaNotificationState]s.
@visibleForTesting
class MediaNotificationHandler extends BaseAudioHandler with SeekHandler {
  final _commands = StreamController<MediaCommand>.broadcast();
  Stream<MediaCommand> get commands => _commands.stream;

  @override
  Future<void> play() async => _commands.add(MediaCommand.play);

  @override
  Future<void> pause() async => _commands.add(MediaCommand.pause);

  @override
  Future<void> stop() async => _commands.add(MediaCommand.stop);

  @override
  Future<void> seek(Duration position) async =>
      _commands.add(MediaCommand.seek(position));

  void update(MediaNotificationState? state) {
    if (state == null) {
      playbackState.add(PlaybackState());
      mediaItem.add(null);
    } else {
      final item = MediaItem(
        id: state.id,
        title: state.title,
        artist: state.artist,
        album: state.album,
        genre: state.genre,
        artUri: state.artUri ?? _defaultAlbumArt,
        duration: state.duration,
      );
      if (item != mediaItem.value) mediaItem.add(item);

      playbackState.add(
        PlaybackState(
          controls: [
            // TODO: Use custom icons
            if (state.isPlaying) MediaControl.pause else MediaControl.play,
            const MediaControl(
              androidIcon: "drawable/ic_replay_10",
              label: "Rewind",
              action: MediaAction.rewind,
            ),
            const MediaControl(
              androidIcon: "drawable/ic_forward_10",
              label: "Fast Forward",
              action: MediaAction.fastForward,
            ),
          ],
          systemActions: const {
            MediaAction.playPause,
            MediaAction.seek,
            MediaAction.seekForward,
            MediaAction.seekBackward,
          },
          processingState: AudioProcessingState.ready,
          playing: state.isPlaying,
          updatePosition: state.position,
          bufferedPosition: state.duration ?? Duration.zero,
          speed: state.speed,
          repeatMode: AudioServiceRepeatMode.all,
        ),
      );
    }
  }

  Future<void> dispose() async {
    await _commands.close();
  }
}
