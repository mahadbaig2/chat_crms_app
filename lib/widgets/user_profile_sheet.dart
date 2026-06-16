import 'package:flutter/material.dart';
import '../models/conversation.dart';
import '../widgets/app_avatar.dart';

/// WhatsApp-style contact sheet when tapping an @mention in group chat.
class UserProfileSheet extends StatelessWidget {
  final ConversationParticipant participant;
  final String? myId;
  final VoidCallback onClose;
  final VoidCallback? onMessage;

  const UserProfileSheet({
    super.key,
    required this.participant,
    required this.onClose,
    this.myId,
    this.onMessage,
  });

  static Future<void> show(
    BuildContext context, {
    required ConversationParticipant participant,
    String? myId,
    VoidCallback? onMessage,
  }) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => UserProfileSheet(
        participant: participant,
        myId: myId,
        onClose: () => Navigator.pop(ctx),
        onMessage: onMessage,
      ),
    );
  }

  bool get _isMe => participant.userId == myId;

  String _presenceLabel() {
    if (_isMe) return 'You';
    if (participant.isOnline) return 'Online';
    if (participant.lastSeenAt != null) {
      final diff = DateTime.now().difference(participant.lastSeenAt!);
      if (diff.inMinutes < 1) return 'Last seen just now';
      if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';
      if (diff.inHours < 24) return 'Last seen ${diff.inHours}h ago';
      return 'Last seen recently';
    }
    return 'Offline';
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Contact info',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: onClose,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AppAvatar(
                url: participant.profilePhotoUrl,
                name: participant.fullName,
                size: 96,
                isOnline: participant.isOnline && !_isMe,
              ),
              const SizedBox(height: 12),
              Text(
                participant.fullName + (_isMe ? ' (you)' : ''),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                _presenceLabel(),
                style: TextStyle(fontSize: 13, color: Colors.grey[600]),
              ),
              if (participant.role != 'member') ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.grey[400]!),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    participant.role.toUpperCase(),
                    style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                  ),
                ),
              ],
              if (!_isMe && onMessage != null) ...[
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075E54),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      onClose();
                      onMessage!();
                    },
                    child: Text('Message ${participant.fullName.split(' ').first}'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
