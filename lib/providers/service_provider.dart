import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../services/media_service.dart';
import '../services/notification_service.dart';
import '../services/audio_recorder_service.dart';
import '../services/sound_service.dart';
import '../repositories/device_repository.dart';
import 'auth_provider.dart';

final mediaServiceProvider = Provider((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return MediaService(dio);
});

final deviceRepositoryProvider = Provider((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return DeviceRepository(dio);
});

final notificationServiceProvider = Provider((ref) {
  return NotificationService();
});

final audioRecorderServiceProvider = Provider((ref) {
  final service = AudioRecorderService();
  ref.onDispose(() => service.dispose());
  return service;
});

final soundServiceProvider = Provider((ref) {
  return SoundService();
});
