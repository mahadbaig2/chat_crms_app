import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

class AudioRecorderService {
  final AudioRecorder _recorder = AudioRecorder();
  String? _currentPath;
  StreamSubscription<Amplitude>? _ampSub;
  final _amplitudeController = StreamController<double>.broadcast();
  DateTime? _startedAt;
  DateTime? _pausedAt;
  int _totalPausedMs = 0;

  Stream<double> get amplitudeStream => _amplitudeController.stream;
  String? get currentPath => _currentPath;

  int get elapsedMs {
    if (_startedAt == null) return 0;
    final end = _pausedAt ?? DateTime.now();
    return end.difference(_startedAt!).inMilliseconds - _totalPausedMs;
  }

  Future<bool> startRecording() async {
    _startedAt = null;
    _pausedAt = null;
    _totalPausedMs = 0;

    if (kIsWeb) {
      if (!await _recorder.hasPermission()) return false;
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: '');
    } else {
      var hasMic = await _recorder.hasPermission();
      if (!hasMic) {
        final status = await Permission.microphone.request();
        hasMic = status.isGranted;
      }
      if (!hasMic) return false;

      final directory = await getTemporaryDirectory();
      _currentPath = '${directory.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: _currentPath!,
      );
    }

    _startedAt = DateTime.now();
    _ampSub?.cancel();
    _ampSub = _recorder
        .onAmplitudeChanged(const Duration(milliseconds: 80))
        .listen((amp) => _amplitudeController.add(amp.current));
    return true;
  }

  Future<void> pauseRecording() async {
    if (await _recorder.isRecording()) {
      _pausedAt ??= DateTime.now();
      await _recorder.pause();
    }
  }

  Future<void> resumeRecording() async {
    if (await _recorder.isPaused()) {
      if (_pausedAt != null) {
        _totalPausedMs += DateTime.now().difference(_pausedAt!).inMilliseconds;
        _pausedAt = null;
      }
      await _recorder.resume();
    }
  }

  bool get isPaused => _pausedAt != null;

  Future<XFile?> stopRecording() async {
    _ampSub?.cancel();
    _ampSub = null;
    final path = await _recorder.stop();
    final resolved = path ?? _currentPath;
    _currentPath = null;
    _startedAt = null;
    _pausedAt = null;
    _totalPausedMs = 0;

    if (resolved == null || resolved.isEmpty) return null;

    if (!kIsWeb) {
      final file = File(resolved);
      if (!await file.exists()) return null;
      final size = await file.length();
      if (size < 100) return null;
      return XFile(resolved, mimeType: 'audio/mp4', name: 'voice.m4a');
    }
    return XFile(resolved, mimeType: 'audio/mp4', name: 'voice.m4a');
  }

  Future<void> cancelRecording() async {
    _ampSub?.cancel();
    _ampSub = null;
    _startedAt = null;
    _pausedAt = null;
    _totalPausedMs = 0;
    try {
      if (await _recorder.isRecording() || await _recorder.isPaused()) {
        await _recorder.stop();
      }
    } catch (_) {}
    if (!kIsWeb && _currentPath != null) {
      final file = File(_currentPath!);
      if (await file.exists()) await file.delete();
    }
    _currentPath = null;
  }

  Future<void> dispose() async {
    await cancelRecording();
    if (!_amplitudeController.isClosed) {
      await _amplitudeController.close();
    }
    await _recorder.dispose();
  }
}

/// Configure global audio session once for reliable playback on Android/iOS.
Future<void> configureAudioSession() async {
  if (kIsWeb) return;
  await AudioPlayer.global.setAudioContext(
    AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: true,
        stayAwake: false,
        contentType: AndroidContentType.music,
        usageType: AndroidUsageType.media,
        audioFocus: AndroidAudioFocus.gain,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: {AVAudioSessionOptions.defaultToSpeaker},
      ),
    ),
  );
}
