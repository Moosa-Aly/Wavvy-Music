import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/audio_player_service.dart';
import '../theme/app_colors.dart';
import '../utils/app_haptics.dart';

class VolumeSliderPopup extends StatefulWidget {
  const VolumeSliderPopup({super.key});

  @override
  State<VolumeSliderPopup> createState() => _VolumeSliderPopupState();
}

class _VolumeSliderPopupState extends State<VolumeSliderPopup> {
  @override
  Widget build(BuildContext context) {
    return Selector<AudioPlayerService, double>(
      selector: (context, audio) => audio.volume,
      builder: (context, volume, child) {
        return Container(
          width: 60,
          height: 200,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 20,
                offset: const Offset(0, 10),
              )
            ]
          ),
          child: Column(
            children: [
              Icon(
                volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                color: AppColors.primaryContainer,
                size: 24,
              ),
              Expanded(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 4,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
                      activeTrackColor: AppColors.primaryContainer,
                      inactiveTrackColor: AppColors.surfaceVariant,
                      thumbColor: Colors.white,
                    ),
                    child: Slider(
                      value: volume,
                      min: 0.0,
                      max: 1.0,
                      onChanged: (val) {
                        Provider.of<AudioPlayerService>(context, listen: false).setVolume(val);
                      },
                      onChangeEnd: (val) {
                        AppHaptics.selectionClick(context);
                      },
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
