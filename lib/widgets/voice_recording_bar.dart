import 'package:flutter/material.dart';

/// WhatsApp-style in-composer voice recording bar with live waveform.
class VoiceRecordingBar extends StatelessWidget {
  final int elapsedMs;
  final bool isPaused;
  final bool isSending;
  final List<double> amplitudes;
  final VoidCallback onCancel;
  final VoidCallback onTogglePause;
  final VoidCallback onSend;

  const VoiceRecordingBar({
    super.key,
    required this.elapsedMs,
    required this.isPaused,
    required this.isSending,
    required this.amplitudes,
    required this.onCancel,
    required this.onTogglePause,
    required this.onSend,
  });

  String _formatDuration(int ms) {
    final totalSec = (ms / 1000).floor();
    final min = totalSec ~/ 60;
    final sec = totalSec % 60;
    return '$min:${sec.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.white70),
          onPressed: isSending ? null : onCancel,
          tooltip: 'Delete',
        ),
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: isPaused ? Colors.grey : const Color(0xFFFF375F),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          _formatDuration(elapsedMs),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 28,
            child: _LiveWaveform(amplitudes: amplitudes, isPaused: isPaused),
          ),
        ),
        IconButton(
          icon: Icon(isPaused ? Icons.play_arrow : Icons.pause, color: Colors.white70),
          onPressed: isSending ? null : onTogglePause,
          tooltip: isPaused ? 'Resume' : 'Pause',
        ),
        const SizedBox(width: 4),
        GestureDetector(
          onTap: isSending ? null : onSend,
          child: CircleAvatar(
            radius: 22,
            backgroundColor: const Color(0xFF00A884),
            child: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.send, color: Colors.white, size: 20),
          ),
        ),
      ],
    );
  }
}

class _LiveWaveform extends StatelessWidget {
  final List<double> amplitudes;
  final bool isPaused;

  const _LiveWaveform({required this.amplitudes, required this.isPaused});

  @override
  Widget build(BuildContext context) {
    const barCount = 36;
    final bars = List<double>.generate(barCount, (i) {
      if (amplitudes.isEmpty || isPaused) return 0.15;
      final idx = amplitudes.length - barCount + i;
      if (idx < 0) return 0.12;
      // Amplitude from record package is roughly -160..0 dBFS; map to 0..1.
      final db = amplitudes[idx].clamp(-60.0, 0.0);
      return ((db + 60) / 60).clamp(0.12, 1.0);
    });

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: bars.map((h) {
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 80),
              height: 4 + h * 22,
              decoration: BoxDecoration(
                color: Colors.white54,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
