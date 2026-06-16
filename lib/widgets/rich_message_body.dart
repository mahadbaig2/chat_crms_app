import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../models/message.dart';

class RichMessageBody extends StatefulWidget {
  final String body;
  final List<MessageMention> mentions;
  final bool isMe;
  final TextStyle? style;
  final void Function(String userId)? onMentionTap;

  const RichMessageBody({
    super.key,
    required this.body,
    required this.mentions,
    required this.isMe,
    this.style,
    this.onMentionTap,
  });

  @override
  State<RichMessageBody> createState() => _RichMessageBodyState();
}

class _RichMessageBodyState extends State<RichMessageBody> {
  final _recognizers = <TapGestureRecognizer>[];

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();

    if (widget.mentions.isEmpty) {
      return Text(widget.body, style: widget.style);
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final mentionColor = widget.isMe
        ? Colors.tealAccent[100]
        : (isDarkMode ? Colors.tealAccent : const Color(0xFF075E54));

    final sorted = List<MessageMention>.from(widget.mentions)
      ..sort((a, b) => a.offset.compareTo(b.offset));
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final m in sorted) {
      if (m.offset < cursor || m.offset + m.length > widget.body.length) continue;
      if (m.offset > cursor) {
        spans.add(TextSpan(text: widget.body.substring(cursor, m.offset)));
      }
      TapGestureRecognizer? recognizer;
      if (widget.onMentionTap != null) {
        recognizer = TapGestureRecognizer()..onTap = () => widget.onMentionTap!(m.userId);
        _recognizers.add(recognizer);
      }
      spans.add(TextSpan(
        text: widget.body.substring(m.offset, m.offset + m.length),
        style: TextStyle(
          color: mentionColor,
          fontWeight: FontWeight.bold,
          decoration: widget.onMentionTap != null ? TextDecoration.underline : TextDecoration.none,
          decorationColor: mentionColor,
        ),
        recognizer: recognizer,
      ));
      cursor = m.offset + m.length;
    }

    if (cursor < widget.body.length) {
      spans.add(TextSpan(text: widget.body.substring(cursor)));
    }

    return RichText(text: TextSpan(style: widget.style, children: spans));
  }
}

List<Map<String, dynamic>> buildMentionsPayload(
  String body,
  List<ConversationParticipantLite> participants,
) {
  final mentions = <Map<String, dynamic>>[];
  for (final p in participants) {
    final pattern = '@${p.fullName}';
    var start = 0;
    while (true) {
      final idx = body.indexOf(pattern, start);
      if (idx == -1) break;
      mentions.add({
        'user_id': p.userId,
        'offset': idx,
        'length': pattern.length,
      });
      start = idx + pattern.length;
    }
  }
  return mentions;
}

/// Lightweight participant info for mention scanning.
class ConversationParticipantLite {
  final String userId;
  final String fullName;
  const ConversationParticipantLite({required this.userId, required this.fullName});
}
