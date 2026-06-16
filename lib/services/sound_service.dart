import 'package:audioplayers/audioplayers.dart';

class SoundService {
  final AudioPlayer _player = AudioPlayer();

  Future<void> playNotificationSound() async {
    await _player.play(AssetSource('sounds/notification.mp3'));
  }

  Future<void> playTypingSound() async {
    // Keypad sounds are usually handled by the OS, 
    // but we can add a subtle click if requested.
    await _player.play(AssetSource('sounds/click.mp3'), volume: 0.1);
  }

  void dispose() {
    _player.dispose();
  }
}
