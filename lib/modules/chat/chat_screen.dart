import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/service_provider.dart';
import '../../services/media_service.dart';
import '../../services/gallery_picker_service.dart';
import '../../widgets/voice_recording_bar.dart';
import '../../models/message.dart';
import '../../models/conversation.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/rich_message_body.dart';
import '../../widgets/voice_message_bubble.dart';
import '../../widgets/message_attachments.dart';
import '../../core/utils/media_url_utils.dart';
import '../../core/utils/error_utils.dart';
import '../../core/constants/chat_constants.dart';
import '../../widgets/system_message_bubble.dart';
import '../../widgets/user_profile_sheet.dart';

class ChatScreen extends HookConsumerWidget {
  final String conversationId;
  final String? highlightMessageId;

  const ChatScreen({super.key, required this.conversationId, this.highlightMessageId});

  String _getSubtitle(Conversation? conversation, String? myId) {
    if (conversation == null) return '';
    if (conversation.type == 'group') {
      return '${conversation.participants.length} members';
    }

    final peer = conversation.participants.firstWhere(
      (p) => p.userId != myId,
      orElse: () => conversation.participants.first,
    );

    if (conversation.isOnlineStatus(myId)) return 'online';
    if (peer.lastSeenAt == null) return 'last seen recently';

    final now = DateTime.now();
    final diff = now.difference(peer.lastSeenAt!);

    if (diff.inMinutes < 1) return 'last seen just now';
    if (diff.inMinutes < 60) return 'last seen ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'last seen ${diff.inHours}h ago';
    
    return 'last seen ${DateFormat.yMd().format(peer.lastSeenAt!)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    if (authState.isLoading || authState.valueOrNull == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final messagesAsync = ref.watch(messagesProvider(conversationId));
    final conversation = ref.watch(conversationsProvider).valueOrNull?.firstWhere(
          (c) => c.id == conversationId,
          orElse: () => Conversation(id: conversationId, type: 'direct'),
        );
    final messageController = useTextEditingController();
    final myId = authState.valueOrNull?.id;
    final scrollController = useScrollController();
    final replyToMessage = useState<Message?>(null);
    final editingMessage = useState<Message?>(null);
    final pulsingMessageId = useState<String?>(null);
    final hiddenMessageIds = ref.watch(hiddenMessageIdsProvider);
    final mentionSearchQuery = useState<String?>(null);
    final isUploading = useState(false);
    final isGroup = conversation?.type == 'group';

    // Mark as read when opening or new messages arrive
    useEffect(() {
      if (messagesAsync.hasValue && messagesAsync.value!.isNotEmpty) {
        Future.microtask(() {
          ref.read(messagesProvider(conversationId).notifier).markAsRead();
          ref.read(conversationsProvider.notifier).clearUnread(conversationId);
        });
      }
      return null;
    }, [conversationId, messagesAsync.valueOrNull?.length]);

    // Scroll to / highlight a message from search results.
    useEffect(() {
      if (highlightMessageId == null || !messagesAsync.hasValue) return null;
      Future.delayed(const Duration(milliseconds: 400), () {
        pulsingMessageId.value = highlightMessageId;
        Future.delayed(const Duration(milliseconds: 2000), () {
          if (pulsingMessageId.value == highlightMessageId) {
            pulsingMessageId.value = null;
          }
        });
      });
      return null;
    }, [highlightMessageId, messagesAsync.hasValue]);

    void handleSend() async {
      if (messageController.text.trim().isEmpty) return;
      
      final content = messageController.text.trim();
      final isEditing = editingMessage.value != null;
      final editId = editingMessage.value?.id;
      final replyId = replyToMessage.value?.id;

      messageController.clear();
      editingMessage.value = null;
      replyToMessage.value = null;

      try {
        if (isEditing) {
          await ref.read(messagesProvider(conversationId).notifier).editMessage(
                editId!,
                content,
              );
        } else {
          List<Map<String, dynamic>>? mentions;
          if (isGroup && conversation != null) {
            mentions = buildMentionsPayload(
              content,
              conversation.participants
                  .map((p) => ConversationParticipantLite(userId: p.userId, fullName: p.fullName))
                  .toList(),
            );
            if (mentions.isEmpty) mentions = null;
          }
          await ref.read(messagesProvider(conversationId).notifier).sendMessage(
                content,
                replyToId: replyId,
                mentions: mentions,
              );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to ${isEditing ? 'edit' : 'send'} message: ${ErrorUtils.formatError(e)}')),
          );
        }
      }
      
      // Scroll to bottom
      if (scrollController.hasClients) {
        scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    }

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0B141A) : const Color(0xFFE5DDD5),
      appBar: AppBar(
        elevation: 1,
        titleSpacing: 0,
        backgroundColor: isDarkMode ? const Color(0xFF1F2C34) : null,
        title: InkWell(
          onTap: () => context.push('/chat/$conversationId/info'),
          child: Row(
            children: [
              Hero(
                tag: 'avatar_$conversationId',
                child: AppAvatar(
                  url: conversation?.avatarUrl,
                  name: conversation?.getDisplayName(myId) ?? '?',
                  size: 36,
                  isOnline: conversation?.isOnlineStatus(myId) ?? false,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      conversation?.getDisplayName(myId) ?? 'Chat',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _getSubtitle(conversation, myId),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.normal),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: const [],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: NetworkImage('https://user-images.githubusercontent.com/15075759/28719144-86dc0f70-73b1-11e7-911d-60d70fcded21.png'),
                  opacity: 0.06,
                  fit: BoxFit.cover,
                ),
              ),
              child: messagesAsync.when(
                data: (messages) {
                  final visibleMessages = messages.where((m) => !hiddenMessageIds.contains(m.id)).toList();
                  return ListView.builder(
                    controller: scrollController,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                    itemCount: visibleMessages.length,
                    itemBuilder: (context, index) {
                      final message = visibleMessages[index];
                      final isMe = message.senderId == myId;
                      final isGroup = conversation?.type == 'group';
                      String? senderName;
                      if (isGroup && !isMe && message.senderId != null) {
                        senderName = conversation?.participants
                            .firstWhere((p) => p.userId == message.senderId,
                                orElse: () => const ConversationParticipant(userId: '', fullName: 'User', role: 'member'))
                            .fullName;
                      }

                      return _SwipeToReply(
                        onReply: () => replyToMessage.value = message,
                        child: _MessageBubble(
                        message: message,
                        isMe: isMe,
                        isGroup: isGroup,
                        senderName: senderName,
                        participants: conversation?.participants ?? [],
                        onReply: () => replyToMessage.value = message,
                        onDeleteForMe: () => ref.read(messagesProvider(conversationId).notifier).deleteForMe(message.id),
                        onDeleteForEveryone: () async {
                          try {
                            await ref.read(messagesProvider(conversationId).notifier).deleteForEveryone(message.id);
                          } on DeleteWindowExpiredException {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Delete window expired — message hidden for you only'),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(ErrorUtils.formatError(e))),
                              );
                            }
                          }
                        },
                        onReact: (emoji) => ref.read(messagesProvider(conversationId).notifier).react(message.id, emoji),
                        onUnreact: (emoji) => ref.read(messagesProvider(conversationId).notifier).unreact(message.id, emoji),
                        onEdit: (m) {
                          editingMessage.value = m;
                          messageController.text = m.content ?? '';
                        },
                        onReplyTap: (replyId) {
                          final index = visibleMessages.indexWhere((m) => m.id == replyId);
                          if (index != -1) {
                            scrollController.animateTo(
                              index * 60.0, 
                              duration: const Duration(milliseconds: 600),
                              curve: Curves.easeInOut,
                            );
                            pulsingMessageId.value = replyId;
                            Future.delayed(const Duration(milliseconds: 1200), () {
                              if (pulsingMessageId.value == replyId) {
                                pulsingMessageId.value = null;
                              }
                            });
                          }
                        },
                        isPulsing: pulsingMessageId.value == message.id,
                        myId: myId ?? '',
                      ),
                      );
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (err, st) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          ErrorUtils.formatError(err),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.red),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => ref.read(messagesProvider(conversationId).notifier).fetch(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          _MessageInput(
            controller: messageController,
            onSend: handleSend,
            conversationId: conversationId,
            replyToMessage: replyToMessage.value,
            editingMessage: editingMessage.value,
            onCancelReply: () => replyToMessage.value = null,
            onCancelEdit: () {
              editingMessage.value = null;
              messageController.clear();
            },
            participants: conversation?.participants ?? [],
            isGroup: isGroup,
            onMentionSearch: (query) => mentionSearchQuery.value = query,
            mentionSearchQuery: mentionSearchQuery.value,
            isUploading: isUploading.value,
            setUploading: (val) => isUploading.value = val,
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  final Message message;
  final bool isMe;
  final bool isGroup;
  final String? senderName;
  final List<ConversationParticipant> participants;
  final VoidCallback onReply;
  final VoidCallback onDeleteForMe;
  final Future<void> Function() onDeleteForEveryone;
  final Function(String) onReact;
  final Function(String) onUnreact;
  final Function(Message) onEdit;
  final Function(String) onReplyTap;
  final bool isPulsing;
  final String myId;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    this.isGroup = false,
    this.senderName,
    this.participants = const [],
    required this.onReply,
    required this.onDeleteForMe,
    required this.onDeleteForEveryone,
    required this.onReact,
    required this.onUnreact,
    required this.onEdit,
    required this.onReplyTap,
    this.isPulsing = false,
    required this.myId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    void onMentionTap(String userId) {
      if (!isGroup) return;
      ConversationParticipant? participant;
      for (final p in participants) {
        if (p.userId == userId) {
          participant = p;
          break;
        }
      }
      if (participant == null) return;

      UserProfileSheet.show(
        context,
        participant: participant,
        myId: myId,
        onMessage: () async {
          try {
            final convo = await ref.read(conversationRepositoryProvider).getDirectConversation(userId);
            await ref.read(conversationsProvider.notifier).fetch();
            if (context.mounted) context.push('/chat/${convo.id}');
          } catch (e) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(ErrorUtils.formatError(e))),
              );
            }
          }
        },
      );
    }

    if (message.type == 'system_event') {
      return SystemMessageBubble(
        message: message,
        participants: participants,
        myId: myId,
      );
    }

    if (message.isDeleted) {
      final text = isMe ? '🚫 You deleted this message' : '🚫 This message was deleted';
      return Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            text,
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: isDarkMode ? Colors.white54 : Colors.grey[600],
            ),
          ),
        ),
      );
    }

    Widget content;
    if (message.attachments.isNotEmpty) {
      content = MessageAttachmentsView(
        attachments: message.attachments,
        isMe: isMe,
      );
      if (message.content != null && message.content!.trim().isNotEmpty && !message.isDeleted) {
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            MessageAttachmentsView(attachments: message.attachments, isMe: isMe),
            const SizedBox(height: 6),
            Text(
              message.content!,
              style: TextStyle(
                fontSize: 16,
                color: isMe ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
              ),
            ),
          ],
        );
      }
    } else if (message.type == 'image' && (message.content?.startsWith('http') ?? false)) {
      // Legacy messages that stored URL in body
      content = MessageAttachmentsView(
        attachments: [
          MessageAttachment(
            id: message.id,
            fileUrl: fixMediaUrl(message.content!),
            fileName: 'image.jpg',
            mimeType: 'image/jpeg',
          ),
        ],
        isMe: isMe,
      );
    } else if (message.type == 'audio' || message.type == 'voice') {
      final voice = extractVoice(message.metadata);
      content = voice != null
          ? VoiceMessageBubble(voice: voice, isMe: isMe)
          : Text(
              '🎤 Voice message',
              style: TextStyle(
                fontSize: 16,
                color: isMe ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
                fontStyle: FontStyle.italic,
              ),
            );
    } else {
      String text = message.content ?? '';
      final textStyle = TextStyle(
        fontSize: 16,
        color: isMe ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
      );
      content = message.mentions.isNotEmpty
          ? RichMessageBody(
              body: text,
              mentions: message.mentions,
              isMe: isMe,
              style: textStyle,
              onMentionTap: isGroup ? onMentionTap : null,
            )
          : Text(text, style: textStyle);
    }

    final bubbleColor = isMe
        ? (isDarkMode ? const Color(0xFF005C4B) : const Color(0xFF075E54))
        : (isDarkMode ? const Color(0xFF1F2C34) : Colors.white);

    return TweenAnimationBuilder<double>(
      key: ValueKey(isPulsing),
      duration: const Duration(milliseconds: 1000),
      tween: Tween<double>(begin: isPulsing ? 1.0 : 0.0, end: 0.0),
      builder: (context, value, child) {
        return Container(
          color: Colors.teal.withOpacity(value * 0.3),
          child: child,
        );
      },
      child: GestureDetector(
        onLongPress: () => _showMessageMenu(context),
        child: Align(
          alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              if (senderName != null)
                Padding(
                  padding: const EdgeInsets.only(left: 12, bottom: 2),
                  child: Text(
                    senderName!,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isDarkMode ? Colors.tealAccent[100] : Colors.blueGrey[700],
                    ),
                  ),
                ),
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(12),
                        topRight: const Radius.circular(12),
                        bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
                        bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (message.replyTo != null) ...[
                          InkWell(
                            onTap: () => onReplyTap(message.replyTo!.id),
                            child: _buildReplyPreview(context, message.replyTo!),
                          ),
                          const SizedBox(height: 4),
                        ],
                        content,
                        const SizedBox(height: 2),
                        Align(
                          alignment: Alignment.centerRight,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (message.editedAt != null) ...[
                                Text(
                                  'Edited',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontStyle: FontStyle.italic,
                                    color: isMe ? Colors.white60 : (isDarkMode ? Colors.white60 : Colors.grey[500]),
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              Text(
                                DateFormat.Hm().format(message.sentAt),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isMe ? Colors.white70 : (isDarkMode ? Colors.white60 : Colors.grey[600]),
                                ),
                              ),
                              if (isMe) ...[
                                const SizedBox(width: 4),
                                Builder(
                                  builder: (context) {
                                    bool isRead = false;
                                    bool isDelivered = false;

                                    final others = participants.where((p) => p.userId != message.senderId);
                                    if (others.isNotEmpty) {
                                      isRead = others.every((p) => p.lastReadAt != null && p.lastReadAt!.isAfter(message.sentAt.subtract(const Duration(seconds: 1))));
                                      isDelivered = others.every((p) => p.lastDeliveredAt != null && p.lastDeliveredAt!.isAfter(message.sentAt.subtract(const Duration(seconds: 1))));
                                    } else {
                                      isRead = message.readAt != null;
                                      isDelivered = message.deliveredAt != null;
                                    }

                                    return Icon(
                                      isRead ? Icons.done_all : (isDelivered ? Icons.done_all : Icons.done),
                                      size: 15,
                                      color: isRead
                                          ? Colors.blue[300]
                                          : (isDelivered ? Colors.white70 : Colors.white70),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (message.reactions.isNotEmpty)
                    Positioned(
                      bottom: -8,
                      right: isMe ? null : 0,
                      left: isMe ? 0 : null,
                      child: _buildReactionsRow(context),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReplyPreview(BuildContext context, MessageReply reply) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(
            color: isMe ? Colors.white70 : (isDarkMode ? Colors.tealAccent : const Color(0xFF075E54)),
            width: 4,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reply.senderName ?? 'User',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: isMe ? Colors.white : (isDarkMode ? Colors.tealAccent : const Color(0xFF075E54)),
            ),
          ),
          Text(
            reply.deleted ? 'This message was deleted' : (reply.bodyPreview ?? ''),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: isMe ? Colors.white70 : (isDarkMode ? Colors.white70 : Colors.grey[700]),
              fontStyle: reply.deleted ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReactionsRow(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: message.reactions.map((r) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              '${r.emoji}${r.count > 1 ? ' ${r.count}' : ''}',
              style: const TextStyle(fontSize: 12),
            ),
          );
        }).toList(),
      ),
    );
  }

  void _showMessageMenu(BuildContext context) {
    if (message.type == 'system_event' || message.isDeleted) return;

    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final ageSeconds = DateTime.now().difference(message.sentAt).inSeconds;
    final canDeleteForEveryone = isMe &&
        ageSeconds <= ChatConstants.deleteForEveryoneWindowSeconds;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            // Reaction row
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: ['👍', '❤️', '😂', '😮', '😢', '🙏'].map((emoji) {
                  final reaction = message.reactions.firstWhere((r) => r.emoji == emoji, orElse: () => MessageReaction(emoji: emoji, userIds: [], count: 0));
                  final hasReacted = reaction.userIds.contains(myId);
                  return GestureDetector(
                    onTap: () {
                      if (hasReacted) {
                        onUnreact(emoji);
                      } else {
                        onReact(emoji);
                      }
                      Navigator.pop(context);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: hasReacted ? (isDarkMode ? Colors.teal.withOpacity(0.2) : Colors.teal.withOpacity(0.1)) : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.reply),
              title: const Text('Reply'),
              onTap: () {
                Navigator.pop(context);
                onReply();
              },
            ),
            if (isMe && message.type == 'text' && DateTime.now().difference(message.sentAt).inMinutes < 15)
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit'),
                onTap: () {
                  Navigator.pop(context);
                  onEdit(message);
                },
              ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('Info'),
              onTap: () {
                Navigator.pop(context);
                context.push('/chat/message/${message.id}/info');
              },
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () {
                Clipboard.setData(ClipboardData(text: message.content ?? ''));
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Message copied to clipboard')),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.red),
              title: const Text('Delete', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteDialog(context, canDeleteForEveryone);
              },
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, bool canDeleteForEveryone) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete message?'),
        content: Text(canDeleteForEveryone
            ? 'Would you like to delete this message for yourself or for everyone?'
            : 'This message will be deleted for you only.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              onDeleteForMe();
              Navigator.pop(context);
            },
            child: const Text('Delete for me'),
          ),
          if (canDeleteForEveryone)
            TextButton(
              onPressed: () async {
                Navigator.pop(context);
                await onDeleteForEveryone();
              },
              child: const Text('Delete for everyone', style: TextStyle(color: Colors.red)),
            ),
        ],
      ),
    );
  }
}

class _MessageInput extends HookConsumerWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final String conversationId;
  final Message? replyToMessage;
  final Message? editingMessage;
  final VoidCallback onCancelReply;
  final VoidCallback onCancelEdit;
  final List<ConversationParticipant> participants;
  final bool isGroup;
  final Function(String?) onMentionSearch;
  final String? mentionSearchQuery;
  final bool isUploading;
  final Function(bool) setUploading;

  const _MessageInput({
    required this.controller,
    required this.onSend,
    required this.conversationId,
    this.replyToMessage,
    this.editingMessage,
    required this.onCancelReply,
    required this.onCancelEdit,
    this.participants = const [],
    this.isGroup = false,
    required this.onMentionSearch,
    this.mentionSearchQuery,
    this.isUploading = false,
    required this.setUploading,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    useListenable(controller);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final showEmojiPicker = useState(false);
    final focusNode = useFocusNode();
    final recorder = ref.watch(audioRecorderServiceProvider);

    // Tap-to-record voice note (WhatsApp-style — not hold-to-record).
    final voiceRecording = useState(false);
    final voicePaused = useState(false);
    final voiceSending = useState(false);
    final elapsedMs = useState(0);
    final amplitudes = useState<List<double>>([]);

    useEffect(() {
      if (!voiceRecording.value) return null;
      final timer = Timer.periodic(const Duration(milliseconds: 100), (_) {
        elapsedMs.value = recorder.elapsedMs;
      });
      final ampSub = recorder.amplitudeStream.listen((amp) {
        if (!voicePaused.value) {
          amplitudes.value = [...amplitudes.value, amp];
          if (amplitudes.value.length > 80) {
            amplitudes.value = amplitudes.value.sublist(amplitudes.value.length - 80);
          }
        }
      });
      return () {
        timer.cancel();
        ampSub.cancel();
      };
    }, [voiceRecording.value]);

    Future<void> startVoiceRecording() async {
      final ok = await recorder.startRecording();
      if (!ok) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Microphone permission is required for voice notes')),
          );
        }
        return;
      }
      elapsedMs.value = 0;
      amplitudes.value = [];
      voicePaused.value = false;
      voiceRecording.value = true;
      focusNode.unfocus();
    }

    Future<void> cancelVoiceRecording() async {
      await recorder.cancelRecording();
      voiceRecording.value = false;
      voicePaused.value = false;
      elapsedMs.value = 0;
      amplitudes.value = [];
    }

    Future<void> sendVoiceRecording() async {
      final durationMs = recorder.elapsedMs;
      if (durationMs < 500) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Recording too short — speak for at least 1 second')),
          );
        }
        return;
      }
      voiceSending.value = true;
      try {
        final file = await recorder.stopRecording();
        voiceRecording.value = false;
        voicePaused.value = false;
        if (file == null) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Recording failed — try again')),
            );
          }
          return;
        }
        setUploading(true);
        final voice = await ref.read(mediaServiceProvider).uploadVoice(
              file,
              durationMs: durationMs,
            );
        await ref.read(messagesProvider(conversationId).notifier).sendVoiceMessage(
              voice.toVoiceMetadata(),
            );
        elapsedMs.value = 0;
        amplitudes.value = [];
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Voice note failed: ${ErrorUtils.formatError(e)}')),
          );
        }
      } finally {
        voiceSending.value = false;
        setUploading(false);
      }
    }

    Future<void> toggleVoicePause() async {
      if (voicePaused.value) {
        await recorder.resumeRecording();
        voicePaused.value = false;
      } else {
        await recorder.pauseRecording();
        voicePaused.value = true;
      }
    }

    /// Upload a picked file and send it as a proper attachment message.
    Future<void> _sendAttachment(XFile file, {bool preferBase64 = false}) async {
      setUploading(true);
      try {
        final media = ref.read(mediaServiceProvider);
        FileUploadResult upload;
        if (preferBase64) {
          try {
            upload = await media.uploadImageAsBase64(file);
          } catch (_) {
            upload = await media.uploadFile(file);
          }
        } else {
          upload = await media.uploadFile(file);
        }
        await ref.read(messagesProvider(conversationId).notifier).sendAttachmentMessage(
              upload,
              replyToId: replyToMessage?.id,
            );
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: ${ErrorUtils.formatError(e)}')),
          );
        }
      } finally {
        setUploading(false);
      }
    }

    /// Pick document/file (non-image files)
    void handleDocumentPick() async {
      try {
        final result = await FilePicker.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['pdf', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'txt', 'zip', 'rar'],
          allowMultiple: false,
        );

        if (result != null) {
          final platformFile = result.files.single;
          final XFile file = kIsWeb
              ? XFile.fromData(platformFile.bytes!, name: platformFile.name)
              : XFile(platformFile.path!, name: platformFile.name);
          await _sendAttachment(file);
        }
      } catch (e) {
        debugPrint('File picker error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Upload failed: $e')),
          );
        }
        setUploading(false);
      }
    }

    /// Pick image or video from phone gallery (not file manager).
    void handleGalleryPick() async {
      try {
        final media = await GalleryPickerService.pickWithContext(context);
        if (media != null) {
          final isImage = media.mimeType?.startsWith('image/') ?? true;
          await _sendAttachment(media, preferBase64: isImage);
        }
      } catch (e) {
        debugPrint('Gallery pick error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ErrorUtils.formatError(e))),
          );
        }
        setUploading(false);
      }
    }

    /// Capture photo from camera and upload as base64
    void handleCameraCapture() async {
      try {
        final picker = ImagePicker();
        final image = await picker.pickImage(
          source: ImageSource.camera,
          maxWidth: 1280,
          maxHeight: 1280,
          imageQuality: 85,
          preferredCameraDevice: CameraDevice.rear,
        );
        if (image != null) {
          await _sendAttachment(image, preferBase64: true);
        }
      } catch (e) {
        debugPrint('Camera capture error: $e');
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Camera failed: $e')),
          );
        }
        setUploading(false);
      }
    }

    /// Shows WhatsApp-style attachment picker bottom sheet (Gallery, Camera, Document)
    void showAttachmentPicker() {
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF1F2C34),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
        builder: (sheetContext) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _AttachmentOption(
                    icon: Icons.photo_library_outlined,
                    color: const Color(0xFF007AFF),
                    label: 'Gallery',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      handleGalleryPick();
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.camera_alt_outlined,
                    color: const Color(0xFFFF375F),
                    label: 'Camera',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      handleCameraCapture();
                    },
                  ),
                  _AttachmentOption(
                    icon: Icons.insert_drive_file_outlined,
                    color: const Color(0xFFBF5AF2),
                    label: 'Document',
                    onTap: () {
                      Navigator.pop(sheetContext);
                      handleDocumentPick();
                    },
                  ),
                ],
              ),
            ),
          );
        },
      );
    }

    final matchingParticipants = isGroup
        ? participants.where((p) {
            if (mentionSearchQuery == null) return false;
            final myId = ref.watch(authStateProvider).valueOrNull?.id;
            if (p.userId == myId) return false;
            return p.fullName.toLowerCase().contains(mentionSearchQuery!.toLowerCase());
          }).toList()
        : <ConversationParticipant>[];

    return Column(
      children: [
        if (matchingParticipants.isNotEmpty)
          _buildMentionSuggestions(context, matchingParticipants),
        if (replyToMessage != null) _buildReplyPreview(context, ref),
        if (editingMessage != null) _buildEditPreview(context),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          color: Colors.transparent,
          child: SafeArea(
            child: voiceRecording.value
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1F2C34) : const Color(0xFF075E54),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: VoiceRecordingBar(
                    elapsedMs: elapsedMs.value,
                    isPaused: voicePaused.value,
                    isSending: voiceSending.value,
                    amplitudes: amplitudes.value,
                    onCancel: cancelVoiceRecording,
                    onTogglePause: toggleVoicePause,
                    onSend: sendVoiceRecording,
                    ),
                  )
                : Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
                      borderRadius: BorderRadius.circular(25),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          icon: Icon(
                            showEmojiPicker.value ? Icons.keyboard : Icons.emoji_emotions_outlined,
                            color: isDarkMode ? Colors.white60 : Colors.grey,
                          ),
                          onPressed: () {
                            if (showEmojiPicker.value) {
                              focusNode.requestFocus();
                            } else {
                              focusNode.unfocus();
                            }
                            showEmojiPicker.value = !showEmojiPicker.value;
                          },
                        ),
                        Expanded(
                          child: isUploading
                                  ? const Padding(
                                      padding: EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                                      child: Row(
                                        children: [
                                          SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(strokeWidth: 2),
                                          ),
                                          SizedBox(width: 12),
                                          Text('Uploading...', style: TextStyle(fontSize: 14)),
                                        ],
                                      ),
                                    )
                                  : TextField(
                                  controller: controller,
                                  focusNode: focusNode,
                                  onTap: () => showEmojiPicker.value = false,
                                  onChanged: (val) {
                                    if (val.isNotEmpty) {
                                      ref.read(soundServiceProvider).playTypingSound();
                                    }

                                    final cursorPosition = controller.selection.baseOffset;
                                    // Mention detection (group chats only)
                                    if (isGroup && cursorPosition > 0) {
                                      final textBeforeCursor = val.substring(0, cursorPosition);
                                      final lastAtIndex = textBeforeCursor.lastIndexOf('@');
                                      if (lastAtIndex != -1) {
                                        final query = textBeforeCursor.substring(lastAtIndex + 1);
                                        if (!query.contains(' ')) {
                                          onMentionSearch(query);
                                        } else {
                                          onMentionSearch(null);
                                        }
                                      } else {
                                        onMentionSearch(null);
                                      }
                                    } else {
                                      onMentionSearch(null);
                                    }
                                  },
                                  style: TextStyle(color: isDarkMode ? Colors.white : Colors.black),
                                  decoration: InputDecoration(
                                    hintText: 'Message',
                                    hintStyle: TextStyle(color: isDarkMode ? Colors.white60 : Colors.grey),
                                    border: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                                  ),
                                  maxLines: null,
                                ),
                        ),
                        IconButton(
                          icon: Icon(Icons.attach_file, color: isDarkMode ? Colors.white60 : Colors.grey),
                          onPressed: showAttachmentPicker,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () {
                    if (controller.text.trim().isNotEmpty) {
                      onSend();
                    } else {
                      startVoiceRecording();
                    }
                  },
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: isDarkMode ? const Color(0xFF00A884) : const Color(0xFF075E54),
                    child: Icon(
                      controller.text.trim().isEmpty ? Icons.mic : Icons.send,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showEmojiPicker.value)
          SizedBox(
            height: 250,
            child: EmojiPicker(
              onEmojiSelected: (category, emoji) {
                controller.text = controller.text + emoji.emoji;
              },
              config: Config(
                emojiViewConfig: EmojiViewConfig(
                  backgroundColor: isDarkMode ? const Color(0xFF0B141A) : const Color(0xFFF0F2F5),
                  recentsLimit: 28,
                  buttonMode: ButtonMode.MATERIAL,
                ),
                categoryViewConfig: const CategoryViewConfig(
                  indicatorColor: Color(0xFF075E54),
                  iconColorSelected: Color(0xFF075E54),
                  backspaceColor: Color(0xFF075E54),
                  tabIndicatorAnimDuration: kTabScrollDuration,
                  categoryIcons: CategoryIcons(),
                ),
                skinToneConfig: const SkinToneConfig(
                  enabled: true,
                  dialogBackgroundColor: Colors.white,
                  indicatorColor: Colors.grey,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildMentionSuggestions(BuildContext context, List<ConversationParticipant> matches) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    return Container(
      constraints: const BoxConstraints(maxHeight: 200),
      margin: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: ListView.builder(
        shrinkWrap: true,
        itemCount: matches.length,
        itemBuilder: (context, index) {
          final user = matches[index];
          return ListTile(
            dense: true,
            leading: AppAvatar(url: user.profilePhotoUrl, name: user.fullName, size: 30),
            title: Text(user.fullName),
            onTap: () {
              final val = controller.text;
              final cursorPosition = controller.selection.baseOffset;
              final textBeforeCursor = val.substring(0, cursorPosition);
              final lastAtIndex = textBeforeCursor.lastIndexOf('@');
              
              final newText = val.replaceRange(lastAtIndex, cursorPosition, '@${user.fullName} ');
              controller.text = newText;
              controller.selection = TextSelection.fromPosition(
                TextPosition(offset: lastAtIndex + user.fullName.length + 2),
              );
              onMentionSearch(null);
            },
          );
        },
      ),
    );
  }

  Widget _buildEditPreview(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            const Icon(Icons.edit, color: Colors.teal, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Edit message',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: Colors.teal,
                    ),
                  ),
                  Text(
                    editingMessage?.content ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDarkMode ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: onCancelEdit,
            ),
          ],
        ),
      ),
    );
  }

  String _replyPreviewText() {
    final msg = replyToMessage;
    if (msg == null) return '';
    if (msg.replyTo?.bodyPreview != null && msg.replyTo!.bodyPreview!.isNotEmpty) {
      return msg.replyTo!.bodyPreview!;
    }
    if (msg.attachments.isNotEmpty) {
      final first = msg.attachments.first;
      if (first.mimeType.startsWith('image/')) return '📷 Photo';
      if (first.mimeType.startsWith('video/')) return '🎬 Video';
      return '📎 ${first.fileName}';
    }
    if (msg.type == 'image') return '📷 Photo';
    if (msg.type == 'audio' || msg.type == 'voice') return '🎤 Voice message';
    if (msg.type == 'file') return '📎 File';
    return msg.content ?? '';
  }

  Widget _buildReplyPreview(BuildContext context, WidgetRef ref) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final myId = ref.watch(authStateProvider).valueOrNull?.id;
    final isMe = this.replyToMessage?.senderId == myId;
    
    final conversation = ref.watch(conversationsProvider).valueOrNull?.firstWhere(
          (c) => c.id == this.conversationId,
          orElse: () => Conversation(id: this.conversationId, type: 'direct'),
        );
    
    String senderName = 'User';
    if (isMe) {
      senderName = 'You';
    } else if (this.replyToMessage?.senderId != null) {
      senderName = conversation?.participants
          .firstWhere((p) => p.userId == this.replyToMessage!.senderId,
              orElse: () => const ConversationParticipant(userId: '', fullName: 'User', role: 'member'))
          .fullName ?? 'User';
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: isMe ? Colors.teal : Colors.blue,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    senderName,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isMe ? Colors.teal : Colors.blue,
                    ),
                  ),
                  Text(
                    _replyPreviewText(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDarkMode ? Colors.white70 : Colors.grey[700],
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: onCancelReply,
            ),
          ],
        ),
      ),
    );
  }
}

/// WhatsApp-style swipe-right on a message to trigger reply.
class _SwipeToReply extends StatefulWidget {
  final Widget child;
  final VoidCallback onReply;

  const _SwipeToReply({required this.child, required this.onReply});

  @override
  State<_SwipeToReply> createState() => _SwipeToReplyState();
}

class _SwipeToReplyState extends State<_SwipeToReply> {
  double _dragOffset = 0;
  static const _triggerThreshold = 56.0;
  static const _maxDrag = 72.0;

  void _resetDrag() {
    if (_dragOffset != 0) setState(() => _dragOffset = 0);
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_dragOffset / _triggerThreshold).clamp(0.0, 1.0);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx <= 0) return;
        setState(() {
          _dragOffset = (_dragOffset + details.delta.dx).clamp(0.0, _maxDrag);
        });
      },
      onHorizontalDragEnd: (_) {
        if (_dragOffset >= _triggerThreshold) {
          HapticFeedback.lightImpact();
          widget.onReply();
        }
        _resetDrag();
      },
      onHorizontalDragCancel: _resetDrag,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          if (_dragOffset > 8)
            Positioned(
              left: 4,
              child: Opacity(
                opacity: progress,
                child: Icon(
                  Icons.reply,
                  size: 20,
                  color: progress >= 1 ? Colors.teal : Colors.grey,
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

/// WhatsApp-style attachment option button for the bottom sheet picker
class _AttachmentOption extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final VoidCallback onTap;

  const _AttachmentOption({
    required this.icon,
    required this.color,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 88,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
