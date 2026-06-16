import 'package:dio/dio.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import '../models/conversation.dart';
import '../models/message.dart';
import '../repositories/conversation_repository.dart';
import '../repositories/message_repository.dart';
import '../services/realtime_service.dart';
import '../services/media_service.dart';
import '../core/constants/realtime_events.dart';
import 'auth_provider.dart';

import 'service_provider.dart';

// Repositories & Services Providers
final conversationRepositoryProvider = Provider((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return ConversationRepository(dio);
});

final messageRepositoryProvider = Provider((ref) {
  final dio = ref.watch(dioClientProvider).dio;
  return MessageRepository(dio);
});

final realtimeServiceProvider = Provider((ref) {
  return RealtimeService();
});

final hiddenMessageIdsProvider = StateProvider<Set<String>>((ref) => {});

// State Providers
final conversationsProvider = StateNotifierProvider<ConversationsNotifier, AsyncValue<List<Conversation>>>((ref) {
  final repository = ref.watch(conversationRepositoryProvider);
  final realtime = ref.watch(realtimeServiceProvider);
  return ConversationsNotifier(ref, repository, realtime);
});

class ConversationsNotifier extends StateNotifier<AsyncValue<List<Conversation>>> {
  final Ref _ref;
  final ConversationRepository _repository;
  final RealtimeService _realtime;

  ConversationsNotifier(this._ref, this._repository, this._realtime) : super(const AsyncValue.loading()) {
    fetch();
    _listenToRealtime();
  }

  Future<void> fetch() async {
    try {
      final conversations = await _repository.getConversations();
      state = AsyncValue.data(conversations);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void _listenToRealtime() {
    _realtime.events.listen((event) {
      final eventName = event['event'];
      final data = event['data'];

      if (eventName == RealtimeEvents.messageNew) {
        final conversationId = data['conversation_id'];
        final messageJson = data['message'];
        final message = Message.fromJson(messageJson);
        final myId = _ref.read(authStateProvider).valueOrNull?.id;

        if (message.senderId != myId) {
          _ref.read(soundServiceProvider).playNotificationSound();
        }

        state = state.whenData((list) {
          final index = list.indexWhere((c) => c.id == conversationId);
          if (index == -1) {
            fetch(); // New conversation, refetch list
            return list;
          }

          final conv = list[index];
          final updatedConv = conv.copyWith(
            lastMessage: LastMessage(
              id: message.id,
              senderId: message.senderId,
              messageType: message.type,
              preview: message.content,
              sentAt: message.sentAt,
            ),
            unreadCount: conv.unreadCount + 1,
          );

          final newList = List<Conversation>.from(list);
          newList.removeAt(index);
          newList.insert(0, updatedConv);
          return newList;
        });
      } else if (eventName == RealtimeEvents.conversationCreated) {
        fetch();
      } else if (eventName == RealtimeEvents.conversationUpdated) {
        final conversationJson = data['conversation'];
        if (conversationJson != null) {
          try {
            final updated = Conversation.fromJson(conversationJson as Map<String, dynamic>);
            state = state.whenData((list) {
              final index = list.indexWhere((c) => c.id == updated.id);
              if (index == -1) {
                fetch();
                return list;
              }
              final newList = List<Conversation>.from(list);
              newList[index] = updated;
              return newList;
            });
          } catch (_) {
            fetch();
          }
        } else {
          fetch();
        }
      } else if (eventName == RealtimeEvents.presenceUpdate) {
        final userId = data['user_id'];
        final statusState = data['state'];
        final lastSeenAt = data['last_seen_at'] != null ? DateTime.parse(data['last_seen_at']) : DateTime.now();

        this.state = this.state.whenData((list) {
          return list.map((c) {
            final pIndex = c.participants.indexWhere((p) => p.userId == userId);
            if (pIndex == -1) return c;

            final updatedParticipants = List<ConversationParticipant>.from(c.participants);
            updatedParticipants[pIndex] = updatedParticipants[pIndex].copyWith(
              isOnline: statusState == 'online',
              lastSeenAt: statusState == 'online' ? DateTime.now() : lastSeenAt,
            );

            return c.copyWith(participants: updatedParticipants);
          }).toList();
        });
      } else if (eventName == RealtimeEvents.conversationRead) {
        final conversationId = data['conversation_id'];
        final userId = data['user_id'];
        final lastReadAt = DateTime.parse(data['last_read_at']);

        this.state = this.state.whenData((list) {
          return list.map((c) {
            if (c.id != conversationId) return c;
            final pIndex = c.participants.indexWhere((p) => p.userId == userId);
            if (pIndex == -1) return c;

            final updatedParticipants = List<ConversationParticipant>.from(c.participants);
            updatedParticipants[pIndex] = updatedParticipants[pIndex].copyWith(
              lastReadAt: lastReadAt,
            );

            return c.copyWith(participants: updatedParticipants);
          }).toList();
        });
      } else if (eventName == RealtimeEvents.conversationDelivered) {
        final conversationId = data['conversation_id'];
        final userId = data['user_id'];
        final lastDeliveredAt = DateTime.parse(data['last_delivered_at']);

        this.state = this.state.whenData((list) {
          return list.map((c) {
            if (c.id != conversationId) return c;
            final pIndex = c.participants.indexWhere((p) => p.userId == userId);
            if (pIndex == -1) return c;

            final updatedParticipants = List<ConversationParticipant>.from(c.participants);
            updatedParticipants[pIndex] = updatedParticipants[pIndex].copyWith(
              lastDeliveredAt: lastDeliveredAt,
            );

            return c.copyWith(participants: updatedParticipants);
          }).toList();
        });
      } else if (eventName == RealtimeEvents.messageEdited) {
        final conversationId = data['conversation_id'];
        final messageJson = data['message'];
        final message = Message.fromJson(messageJson);

        state = state.whenData((list) {
          final index = list.indexWhere((c) => c.id == conversationId);
          if (index == -1) return list;

          final conv = list[index];
          if (conv.lastMessage?.id != message.id) return list;

          final updatedConv = conv.copyWith(
            lastMessage: conv.lastMessage?.copyWith(
              preview: message.content,
            ),
          );

          final newList = List<Conversation>.from(list);
          newList[index] = updatedConv;
          return newList;
        });
      } else if (eventName == RealtimeEvents.messageDeleted) {
        final conversationId = data['conversation_id'];
        final messageId = data['message_id'];

        state = state.whenData((list) {
          final index = list.indexWhere((c) => c.id == conversationId);
          if (index == -1) return list;

          final conv = list[index];
          if (conv.lastMessage?.id != messageId) return list;

          final updatedConv = conv.copyWith(
            lastMessage: conv.lastMessage?.copyWith(
              preview: 'This message was deleted',
            ),
          );

          final newList = List<Conversation>.from(list);
          newList[index] = updatedConv;
          return newList;
        });
      } else if (eventName == RealtimeEvents.conversationMemberAdded ||
          eventName == RealtimeEvents.conversationMemberRemoved ||
          eventName == RealtimeEvents.conversationUpdated) {
        fetch();
      }
    });
  }

  void clearUnread(String conversationId) {
    state = state.whenData((list) {
      return list.map((c) => c.id == conversationId ? c.copyWith(unreadCount: 0) : c).toList();
    });
  }
}

final messagesProvider = StateNotifierProvider.family<MessagesNotifier, AsyncValue<List<Message>>, String>((ref, conversationId) {
  final repository = ref.watch(messageRepositoryProvider);
  final realtime = ref.watch(realtimeServiceProvider);
  return MessagesNotifier(ref, repository, realtime, conversationId);
});

class MessagesNotifier extends StateNotifier<AsyncValue<List<Message>>> {
  final Ref _ref;
  final MessageRepository _repository;
  final RealtimeService _realtime;
  final String _conversationId;

  MessagesNotifier(this._ref, this._repository, this._realtime, this._conversationId) : super(const AsyncValue.loading()) {
    fetch();
    _listenToRealtime();
    _realtime.joinConversation(_conversationId);
  }

  @override
  void dispose() {
    _realtime.leaveConversation(_conversationId);
    super.dispose();
  }

  Future<void> fetch() async {
    try {
      final messages = await _repository.getMessages(_conversationId);
      state = AsyncValue.data(messages);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void _listenToRealtime() {
    _realtime.events.listen((event) {
      final eventName = event['event'];
      final data = event['data'];

      if (data['conversation_id'] == _conversationId) {
        if (eventName == RealtimeEvents.messageNew) {
          final message = Message.fromJson(data['message']);
          state = state.whenData((list) {
            if (list.any((m) => m.id == message.id)) return list;
            return [message, ...list];
          });
        } else if (eventName == RealtimeEvents.messageEdited) {
          final message = Message.fromJson(data['message']);
          state = state.whenData((list) => list.map((m) => m.id == message.id ? message : m).toList());
        } else if (eventName == RealtimeEvents.messageDeleted) {
          final messageId = data['message_id'];
          final deletedAt = DateTime.parse(data['deleted_at']);
          state = state.whenData((list) => list.map((m) {
            if (m.id != messageId) return m;
            return m.copyWith(
              isDeleted: true,
              deletedAt: deletedAt,
              content: null,
              attachments: [],
              metadata: null,
            );
          }).toList());
        } else if (eventName == RealtimeEvents.conversationMemberAdded ||
            eventName == RealtimeEvents.conversationMemberRemoved ||
            eventName == RealtimeEvents.conversationUpdated) {
          fetch();
        } else if (eventName == RealtimeEvents.messageReactionChanged) {
          final messageId = data['message_id'];
          final reactionsJson = data['reactions'] as List;
          final reactions = reactionsJson.map((j) => MessageReaction.fromJson(j)).toList();
          state = state.whenData((list) => list.map((m) => m.id == messageId ? m.copyWith(reactions: reactions) : m).toList());
        } else if (eventName == RealtimeEvents.conversationRead) {
          final userId = data['user_id'];
          final lastReadAt = DateTime.parse(data['last_read_at']);
          state = state.whenData((list) => list.map((m) {
            if (m.senderId != userId && m.sentAt.isBefore(lastReadAt.add(const Duration(seconds: 1)))) {
              return m.copyWith(readAt: lastReadAt);
            }
            return m;
          }).toList());
        } else if (eventName == RealtimeEvents.conversationDelivered) {
          final userId = data['user_id'];
          final lastDeliveredAt = DateTime.parse(data['last_delivered_at']);
          state = state.whenData((list) => list.map((m) {
            if (m.senderId != userId && m.sentAt.isBefore(lastDeliveredAt.add(const Duration(seconds: 1)))) {
              return m.copyWith(deliveredAt: lastDeliveredAt);
            }
            return m;
          }).toList());
        }
      }
    });
  }

  Future<void> sendMessage(
    String content, {
    String? type,
    String? replyToId,
    List<Map<String, dynamic>>? mentions,
    Map<String, dynamic>? metadata,
    List<Map<String, dynamic>>? attachments,
  }) async {
    try {
      final message = await _repository.sendMessage(
        _conversationId,
        content: content,
        type: type,
        replyToId: replyToId,
        mentions: mentions,
        metadata: metadata,
        attachments: attachments,
      );
      state = state.whenData((list) {
        if (list.any((m) => m.id == message.id)) return list;
        return [message, ...list];
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendAttachmentMessage(
    FileUploadResult upload, {
    String? replyToId,
  }) async {
    try {
      final message = await _repository.sendMessage(
        _conversationId,
        type: upload.messageType,
        replyToId: replyToId,
        attachments: [upload.toAttachmentPayload()],
      );
      state = state.whenData((list) {
        if (list.any((m) => m.id == message.id)) return list;
        return [message, ...list];
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> sendVoiceMessage(Map<String, dynamic> voiceMetadata) async {
    try {
      final message = await _repository.sendMessage(
        _conversationId,
        type: 'audio',
        metadata: voiceMetadata,
      );
      state = state.whenData((list) {
        if (list.any((m) => m.id == message.id)) return list;
        return [message, ...list];
      });
    } catch (e) {
      rethrow;
    }
  }

  Future<void> markAsRead() async {
    final list = state.valueOrNull;
    if (list == null || list.isEmpty) return;
    
    final lastMessage = list.first;
    try {
      await _repository.markRead(_conversationId, lastMessage.id);
    } catch (e) {
      // Ignore errors for markRead
    }
  }

  Future<void> react(String messageId, String emoji) async {
    try {
      await _repository.addReaction(messageId, emoji);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> unreact(String messageId, String emoji) async {
    try {
      await _repository.removeReaction(messageId, emoji);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> deleteForEveryone(String messageId) async {
    try {
      await _repository.deleteForEveryone(messageId);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        final data = e.response?.data;
        final code = data is Map ? data['code'] as String? : null;
        if (code == 'MESSAGE_DELETE_WINDOW_EXPIRED') {
          deleteForMe(messageId);
          throw DeleteWindowExpiredException();
        }
      }
      rethrow;
    }
  }

  void deleteForMe(String messageId) {
    _ref.read(hiddenMessageIdsProvider.notifier).update((state) => {...state, messageId});
  }

  Future<void> editMessage(String messageId, String content) async {
    try {
      final message = await _repository.editMessage(messageId, content);
      state = state.whenData((list) => list.map((m) => m.id == message.id ? message : m).toList());
    } catch (e) {
      rethrow;
    }
  }
}

class DeleteWindowExpiredException implements Exception {}
