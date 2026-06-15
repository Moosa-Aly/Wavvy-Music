import '../utils/logger.dart';
import 'package:volume_controller/volume_controller.dart';


class VolumeHandler {
  static void init(Function(double) onVolumeChanged) {
    try {
      VolumeController.instance.showSystemUI = true;
      VolumeController.instance.addListener((volume) {
        onVolumeChanged(volume);
      });
    } catch (e) {
      appLogger.e('VolumeController init error: $e');
    }
  }

  static Future<double> getVolume() async {
    try {
      return await VolumeController.instance.getVolume();
    } catch (e) {
      appLogger.e('VolumeController get error: $e');
      return 1.0;
    }
  }

  static Future<void> setVolume(double volume) async {
    try {
      VolumeController.instance.showSystemUI = true;
      await VolumeController.instance.setVolume(volume);
    } catch (e) {
      appLogger.e('VolumeController set error: $e');
    }
  }
}
