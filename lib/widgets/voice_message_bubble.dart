import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../core/utils/media_url_utils.dart';

class VoiceMedia {
  final String url;
  final String mimeType;
  final int sizeBytes;
  final int durationMs;

  const VoiceMedia({
    required this.url,
    required this.mimeType,
    required this.sizeBytes,
    required this.durationMs,
  });

  factory VoiceMedia.fromMetadata(Map<String, dynamic>? metadata) {
    final voice = _readVoiceMap(metadata);
    if (voice == null) throw ArgumentError('voice missing in metadata');
    return VoiceMedia(
      url: fixMediaUrl(voice['url'] as String? ?? ''),
      mimeType: voice['mime_type'] as String? ?? 'audio/mp4',
      sizeBytes: (voice['size_bytes'] as num?)?.toInt() ?? 0,
      durationMs: (voice['duration_ms'] as num?)?.toInt() ?? 0,
    );
  }
}

Map<String, dynamic>? _readVoiceMap(Map<String, dynamic>? metadata) {
  if (metadata == null) return null;
  final voice = metadata['voice'];
  if (voice is Map<String, dynamic>) return voice;
  if (voice is Map) return Map<String, dynamic>.from(voice);
  return null;
}

VoiceMedia? extractVoice(Map<String, dynamic>? metadata) {
  final voice = _readVoiceMap(metadata);
  if (voice == null) return null;
  final url = voice['url'];
  if (url is! String || url.isEmpty) return null;
  return VoiceMedia(
    url: fixMediaUrl(url),
    mimeType: voice['mime_type'] as String? ?? 'audio/mp4',
    sizeBytes: (voice['size_bytes'] as num?)?.toInt() ?? 0,
    durationMs: (voice['duration_ms'] as num?)?.toInt() ?? 0,
  );
}

List<double> _generateWaveform(String seed, int count) {
  var hash = 0;
  for (final c in seed.codeUnits) {
    hash = ((hash << 5) - hash + c) & 0x7fffffff;
  }
  final rng = Random(hash);
  return List.generate(count, (_) => 0.25 + rng.nextDouble() * 0.75);
}

class VoiceMessageBubble extends HookWidget {
  final VoiceMedia voice;
  final bool isMe;

  const VoiceMessageBubble({super.key, required this.voice, required this.isMe});

  String _formatMs(int ms) {
    final totalSec = max(0, (ms / 1000).floor());
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '$min:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final player = useMemoized(() => AudioPlayer());
    final isPlaying = useState(false);
    final positionMs = useState(0);
    final durationMs = useState(voice.durationMs);
    final loadError = useState(false);
    final bars = useMemoized(() => _generateWaveform(voice.url, 28), [voice.url]);

    useEffect(() {
      player.setReleaseMode(ReleaseMode.stop);

      final sub1 = player.onPositionChanged.listen((p) {
        positionMs.value = p.inMilliseconds;
      });
      final sub2 = player.onDurationChanged.listen((d) {
        if (d.inMilliseconds > 0) durationMs.value = d.inMilliseconds;
      });
      final sub3 = player.onPlayerComplete.listen((_) {
        isPlaying.value = false;
        positionMs.value = 0;
      });
      return () {
        sub1.cancel();
        sub2.cancel();
        sub3.cancel();
        player.dispose();
      };
    }, [player]);

    Future<void> togglePlay() async {
      try {
        if (isPlaying.value) {
          await player.pause();
          isPlaying.value = false;
        } else {
          loadError.value = false;
          final url = fixMediaUrl(voice.url);
          await player.stop();
          await player.play(UrlSource(url, mimeType: voice.mimeType));
          isPlaying.value = true;
        }
      } catch (e) {
        debugPrint('Voice playback failed: $e url=${voice.url}');
        loadError.value = true;
        isPlaying.value = false;
      }
    }

    final total = durationMs.value > 0 ? durationMs.value : voice.durationMs;
    final progress = total > 0 ? positionMs.value / total : 0.0;
    final playedBars = (progress * bars.length).floor();
    final timeLabel = isPlaying.value ? _formatMs(positionMs.value) : _formatMs(total);

    final activeColor = isMe ? Colors.white : (isDarkMode ? Colors.tealAccent : const Color(0xFF075E54));
    final inactiveColor = isMe ? Colors.white38 : (isDarkMode ? Colors.white24 : Colors.grey[400]!);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(loadError.value ? Icons.error_outline : (isPlaying.value ? Icons.pause : Icons.play_arrow)),
          color: loadError.value
              ? Colors.redAccent
              : (isMe ? Colors.white : (isDarkMode ? Colors.white70 : Colors.grey[700])),
          onPressed: togglePlay,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        ),
        SizedBox(
          width: 130,
          height: 28,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: List.generate(bars.length, (i) {
              final h = bars[i];
              final active = i <= playedBars;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 0.5),
                  child: Container(
                    height: 4 + h * 20,
                    decoration: BoxDecoration(
                      color: active ? activeColor : inactiveColor,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          timeLabel,
          style: TextStyle(
            fontSize: 12,
            color: isMe ? Colors.white70 : (isDarkMode ? Colors.white70 : Colors.grey[700]),
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 4),
        Icon(Icons.mic, size: 16, color: isMe ? Colors.white70 : (isDarkMode ? Colors.white70 : Colors.grey[700])),
      ],
    );
  }
}
