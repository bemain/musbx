import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/song/playback_repository.dart';
import 'package:musbx/songs/equalizer/equalizer_sliders.dart';
import 'package:provider/provider.dart';

/// A bottom sheet holding the equalizer sliders for the loaded song.
class EqualizerSheet extends StatelessWidget {
  const EqualizerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final PlaybackRepository playback = context.watch();

    final numBands = playback.numEqualizerBands;
    final bool isReset = numBands == null
        ? true
        : [for (int i = 0; i < numBands; i++) playback.getBandGain(i)].every(
            (gain) =>
                gain?.toStringAsFixed(2) ==
                PlaybackRepository.equalizerDefaultGain.toStringAsFixed(2),
          );

    return SizedBox(
      height: 280,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: Center(
                    child: Text(
                      "Equalizer",
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    iconSize: 20,
                    onPressed: isReset
                        ? null
                        : () {
                            for (int i = 0; i < numBands; i++) {
                              playback.setBandGain(
                                i,
                                PlaybackRepository.equalizerDefaultGain,
                              );
                            }
                          },
                    icon: const Icon(Symbols.refresh),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: EqualizerSliders(),
          ),
          const SizedBox(height: 12),
          DefaultTextStyle.merge(
            style: Theme.of(context).textTheme.labelMedium,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Bass"),
                  ),
                  Text("Mid-range"),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text("Treble"),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
