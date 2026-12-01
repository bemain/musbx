import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/metronome/metronome_repository.dart';
import 'package:musbx/metronome/bpm_buttons.dart';
import 'package:musbx/metronome/bpm_slider.dart';
import 'package:musbx/metronome/bpm_tapper.dart';
import 'package:musbx/metronome/count_display.dart';
import 'package:musbx/metronome/higher.dart';
import 'package:musbx/metronome/notification_indicator.dart';
import 'package:musbx/metronome/play_button.dart';
import 'package:musbx/metronome/subdivisions.dart';
import 'package:musbx/metronome/volume_indicator.dart';
import 'package:musbx/widgets/default_app_bar.dart';
import 'package:musbx/widgets/flat_card.dart';
import 'package:provider/provider.dart';

/// Page for controlling the [Metronome], including:
/// - Play / pause button
/// - Buttons, a slider and a tap target for setting the bpm
/// - Buttons for setting the beats per bar and the subdivisions
/// - Buttons for muting it and for managing its notification
class MetronomePage extends StatelessWidget {
  const MetronomePage({super.key});

  @override
  Widget build(BuildContext context) {
    const EdgeInsets cardPadding = EdgeInsets.only(
      top: 16,
      bottom: 8,
      left: 8,
      right: 8,
    );

    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: const DefaultAppBar(),
      body: ListenableBuilder(
        listenable: context.read<MetronomeRepository>(),
        builder: (context, child) => Padding(
          padding: EdgeInsets.only(left: 8, right: 8, bottom: 8),
          child: Column(
            children: [
              Higher(),
              SizedBox(height: 8),
              Subdivisions(),
              SizedBox(height: 8),
              Expanded(
                child: FlatCard(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PlayButton(),
                      Padding(
                        padding: cardPadding,
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: CountDisplay(),
                        ),
                      ),
                      Padding(
                        padding: cardPadding,
                        child: Align(
                          alignment: Alignment.bottomRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              VolumeIndicator(),
                              MetronomeNotificationIndicator(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  BpmButtons(),
                  BpmTapper(),
                ],
              ),
              BpmSlider(),
            ],
          ),
        ),
      ),
    );
  }
}
