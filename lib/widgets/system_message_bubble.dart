import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../models/message.dart';

/// WhatsApp-style centered system log (join/leave/delete/group updates).
class SystemMessageBubble extends StatelessWidget {
  final Message message;
  final List<ConversationParticipant> participants;
  final String? myId;

  const SystemMessageBubble({
    super.key,
    required this.message,
    this.participants = const [],
    this.myId,
  });

  String _name(String? userId) {
    if (userId == null) return 'Someone';
    if (userId == myId) return 'You';
    for (final p in participants) {
      if (p.userId == userId) return p.fullName.split(' ').first;
    }
    return 'Someone';
  }

  String _formatText() {
    final meta = message.metadata;
    final event = meta?['event'] as String?;
    final body = message.content?.trim();

    if (event != null) {
      switch (event) {
        case 'group.member_added':
          final actor = _name(meta?['actor_user_id'] as String?);
          final ids = (meta?['user_ids'] as List?)?.cast<String>() ?? [];
          if (ids.length == 1) {
            return '$actor added ${_name(ids.first)}';
          }
          return '$actor added ${ids.length} members';
        case 'group.member_removed':
          final actor = _name(meta?['actor_user_id'] as String?);
          final removed = _name(meta?['user_id'] as String?);
          return '$actor removed $removed';
        case 'group.updated':
          return body ?? 'Group info was updated';
        case 'group.created':
          return body ?? 'Group created';
        case 'message.deleted_for_everyone':
          return _name(meta?['actor_user_id'] as String?) + ' deleted this message';
        default:
          break;
      }
    }

    return body ?? 'System update';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isDarkMode
                ? Colors.white.withValues(alpha: 0.08)
                : Colors.blueGrey.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            _formatText(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: isDarkMode ? Colors.white70 : Colors.blueGrey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
