import 'package:material_plus/material_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/song/playback_repository.dart';
import 'package:musbx/songs/analyzer/chords_display.dart';
import 'package:musbx/songs/analyzer/waveform_widget.dart';
import 'package:musbx/widgets/flat_card.dart';
import 'package:provider/provider.dart';

/// The waveform and the chords of the loaded song, side by side on one card.
///
/// Dragging horizontally scrubs through the song; pinching zooms between
/// [minDurationShown] and [maxDurationShown].
class WaveformCard extends StatefulWidget {
  /// The closest the user can zoom in.
  static const Duration minDurationShown = Duration(seconds: 7);

  /// The furthest the user can zoom out.
  static const Duration maxDurationShown = Duration(seconds: 10);

  /// How much of the song is shown before the user zooms.
  static const Duration defaultDurationShown = Duration(seconds: 8);

  const WaveformCard({
    super.key,
    this.scaleSpeed = 1 / 256,
    this.radius = const BorderRadius.all(Radius.circular(32)),
  });

  /// Whether the MusicPlayer was playing before the user began dragging.
  static bool wasPlayingBeforeChange = false;

  /// The duration shown before the user began zooming.
  static Duration durationShownBeforeChange = Duration.zero;

  /// The speed at which the widget scales.
  final double scaleSpeed;

  /// The rounding of the card.
  final BorderRadiusGeometry radius;

  @override
  State<WaveformCard> createState() => _WaveformCardState();
}

/// Holds the zoom, so that it survives the card being rebuilt each time
/// playback changes.
class _WaveformCardState extends State<WaveformCard> {
  /// How much of the song is visible at once, clamped between
  /// [WaveformCard.minDurationShown] and [WaveformCard.maxDurationShown].
  Duration get durationShown => durationShownNotifier.value;
  set durationShown(Duration value) => durationShownNotifier.value = value
      .clamp(WaveformCard.minDurationShown, WaveformCard.maxDurationShown);
  late final ValueNotifier<Duration> durationShownNotifier = ValueNotifier(
    WaveformCard.defaultDurationShown,
  );

  @override
  void dispose() {
    durationShownNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final PlaybackRepository playback = context.read();

    return GestureDetector(
      onScaleStart: (_) {
        if (playback.song != null) {
          WaveformCard.durationShownBeforeChange = durationShown;
          WaveformCard.wasPlayingBeforeChange = playback.isPlaying;
        }
        playback.pause();
      },
      onScaleUpdate: (details) {
        // Seek
        final double dx = details.focalPointDelta.dx;
        playback.position -= durationShown * dx * widget.scaleSpeed;

        // Zoom
        durationShown =
            WaveformCard.durationShownBeforeChange * (1 / details.scale);
      },
      onScaleEnd: (_) {
        playback.seek(playback.position);
        if (WaveformCard.wasPlayingBeforeChange) playback.resume();
      },
      child: FlatCard(
        radius: widget.radius,
        margin: EdgeInsets.symmetric(horizontal: 4),
        child: ValueListenableBuilder(
          valueListenable: durationShownNotifier,
          builder: (context, durationShown, child) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              ChordsDisplay(durationShown: durationShown),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16.0),
                  child: WaveformWidget(durationShown: durationShown),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
