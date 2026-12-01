import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/metronome/metronome_repository.dart';
import 'package:provider/provider.dart';

/// A button muting the metronome, which makes it vibrate the beat instead.
class VolumeIndicator extends StatefulWidget {
  const VolumeIndicator({super.key});

  @override
  State<VolumeIndicator> createState() => _VolumeIndicatorState();
}

class _VolumeIndicatorState extends State<VolumeIndicator> {
  MetronomeRepository get metronome => context.read();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: metronome.volumeNotifier,
      builder: (context, volume, child) {
        final bool isMuted = volume == 0.0;

        return IconButton(
          onPressed: () async {
            metronome.volume = isMuted ? 1.0 : 0.0;
            setState(() {});
          },
          isSelected: isMuted,
          icon: const Icon(Symbols.volume_up),
          selectedIcon: const Icon(Symbols.vibration),
        );
      },
    );
  }
}
