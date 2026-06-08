import 'package:audioplayers/audioplayers.dart';
import 'package:vibration/vibration.dart';

class EmergencyAudioService {
  EmergencyAudioService._internal();

  static final EmergencyAudioService _instance =
      EmergencyAudioService._internal();

  factory EmergencyAudioService() => _instance;

  AudioPlayer _audioPlayer = AudioPlayer();

  bool _isPlaying = false;

  Future<void> startEmergencyAlert() async {
    try {
      if (_isPlaying) return;

      _isPlaying = true;

      // Dispose any existing player first
      try {
        await _audioPlayer.stop();
        await _audioPlayer.dispose();
      } catch (e) {
        print('Cleanup error: $e');
      }
      
      // Create fresh player instance
      _audioPlayer = AudioPlayer();

      // AUDIO SETTINGS
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);

      // PLAY SOUND
      await _audioPlayer.play(
        AssetSource('audio/emergency.mp3'),
      );

      // START VIBRATION
      bool? hasVibrator = await Vibration.hasVibrator();

      if (hasVibrator == true) {
        Vibration.vibrate(
          pattern: [500, 1000, 500, 1000],
          repeat: 1,
        );
      }
    } catch (e) {
      print('Emergency audio error: $e');
      _isPlaying = false;
    }
  }

  Future<void> stopEmergencyAlert() async {
    try {
      _isPlaying = false;

      // Stop audio completely
      await _audioPlayer.stop();
      await _audioPlayer.dispose();
      
      // Create new player instance for next use
      _audioPlayer = AudioPlayer();

      // Stop vibration
      Vibration.cancel();
    } catch (e) {
      print('Stop audio error: $e');
    }
  }

  Future<void> dispose() async {
    _isPlaying = false;
    await _audioPlayer.stop();
    await _audioPlayer.dispose();
  }

  // Force stop method for emergency situations
  static Future<void> forceStopAll() async {
    try {
      final instance = EmergencyAudioService();
      await instance.stopEmergencyAlert();
    } catch (e) {
      print('Force stop error: $e');
    }
  }
}
