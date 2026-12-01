import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/drone/drone_repository.dart';
import 'package:provider/provider.dart';

/// Buttons for moving the drone's root an octave up or down.
class DroneOctave extends StatelessWidget {
  const DroneOctave({super.key, this.size = 64.0});

  /// The font size of the octave number.
  final double size;

  @override
  Widget build(BuildContext context) {
    final DroneRepository drone = context.read();

    return ListenableBuilder(
      listenable: drone,
      builder: (context, child) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Octave",
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: drone.root.octave <= DroneRepository.minOctave
                      ? null
                      : () {
                          drone.root = drone.root.transposed(-12);
                        },
                  color: Theme.of(context).colorScheme.primary,
                  iconSize: 50,
                  icon: const Icon(Symbols.arrow_left_rounded),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0),
                  child: Text(
                    "${drone.root.octave}",
                    style: Theme.of(
                      context,
                    ).textTheme.displayLarge?.copyWith(fontSize: size),
                  ),
                ),
                IconButton(
                  onPressed: drone.root.octave >= DroneRepository.maxOctave
                      ? null
                      : () {
                          drone.root = drone.root.transposed(12);
                        },
                  color: Theme.of(context).colorScheme.primary,
                  iconSize: 50,
                  icon: const Icon(Symbols.arrow_right_rounded),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
