import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/metronome/metronome_repository.dart';
import 'package:provider/provider.dart';
import 'package:volume_controller/volume_controller.dart';

/// Button that sets [Metronome.bpm] based on you tapping.
/// Measures the interval between each tap and averages your taps to estimate
/// a bpm.
class BpmTapper extends StatefulWidget {
  const BpmTapper({
    super.key,
    this.resetDuration = const Duration(
      seconds: 60 ~/ MetronomeRepository.minBpm,
    ),
    this.tapsRemembered = 10,
  });

  /// The sound played when this button is pressed.
  static AudioSource? sound;

  /// How long between two taps for them to be considered seperate, and not
  /// part of the same tempo.
  ///
  /// Defaults to the time between two beats if bpm is [Metronome.minBpm].
  final Duration resetDuration;

  /// How many taps to remember. Only keeps this many of the most recent taps.
  final int tapsRemembered;

  @override
  State<BpmTapper> createState() => _BpmTapperState();
}

class _BpmTapperState extends State<BpmTapper> {
  final Stopwatch stopwatch = Stopwatch();
  final List<int> tapBpms = [];

  @override
  void initState() {
    super.initState();
    if (BpmTapper.sound == null) {
      () async {
        BpmTapper.sound = await SoLoud.instance.loadAsset(
          "assets/sounds/metronome/bpm_tapper.mp3",
        );
      }();
    }
  }

  void _onTap() {
    final MetronomeRepository metronome = context.read();
    final int elapsedMilliseconds = stopwatch.elapsedMilliseconds;

    if (!stopwatch.isRunning ||
        stopwatch.elapsed > widget.resetDuration ||
        elapsedMilliseconds == 0) {
      stopwatch
        ..reset()
        ..start();
      tapBpms.clear();
      return;
    }
    stopwatch
      ..reset()
      ..start();

    // Stop metronome so it doesn't play sound while user is tapping
    metronome.pause();

    tapBpms.add(60000 ~/ elapsedMilliseconds);
    tapBpms.removeRange(0, max(tapBpms.length - widget.tapsRemembered, 0));

    metronome.bpm = tapBpms.reduce((a, b) => a + b) ~/ tapBpms.length;
  }

  Future<void> _giveFeedback() async {
    final MetronomeRepository metronome = context.read();
    if (BpmTapper.sound != null) SoLoud.instance.play(BpmTapper.sound!);

    if (await VolumeController.instance.isMuted() || metronome.volume == 0.0) {
      await HapticFeedback.vibrate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) {
        // Measured before any await, so platform calls don't skew the interval
        _onTap();
        _giveFeedback();
      },
      child: IconButton.outlined(
        onPressed: () {},
        icon: const Padding(
          padding: EdgeInsets.all(10.0),
          child: Icon(Symbols.touch_app),
        ),
      ),
    );
  }
}
