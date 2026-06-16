import 'dart:async';

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../../models/conversation.dart';
import '../../models/search_hit.dart';
import '../../models/user.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_avatar.dart';
import '../../core/utils/error_utils.dart';
import '../../core/constants/chat_constants.dart';

class ConversationListScreen extends HookConsumerWidget {
  const ConversationListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final searchController = useTextEditingController();
    final isSearching = useState(false);
    final debouncedQuery = useState('');
    final memberResults = useState<List<User>>([]);
    final messageHits = useState<List<MessageGlobalSearchHit>>([]);
    final searchLoading = useState(false);

    useEffect(() {
      Timer? timer;
      void onChange() {
        timer?.cancel();
        timer = Timer(ChatConstants.searchDebounce, () {
          debouncedQuery.value = searchController.text.trim();
        });
      }
      searchController.addListener(onChange);
      return () {
        timer?.cancel();
        searchController.removeListener(onChange);
      };
    }, [searchController]);

    useEffect(() {
      Future<void> runSearch() async {
        final q = debouncedQuery.value;
        if (q.length < ChatConstants.searchMinQueryLength) {
          memberResults.value = [];
          messageHits.value = [];
          return;
        }
        searchLoading.value = true;
        try {
          final repo = ref.read(authRepositoryProvider);
          final msgRepo = ref.read(messageRepositoryProvider);
          final results = await Future.wait([
            repo.getWorkspaceMembers(search: q),
            msgRepo.searchGlobal(q, type: 'direct'),
          ]);
          memberResults.value = results[0] as List<User>;
          messageHits.value = results[1] as List<MessageGlobalSearchHit>;
        } catch (_) {
          memberResults.value = [];
          messageHits.value = [];
        } finally {
          searchLoading.value = false;
        }
      }
      if (isSearching.value) runSearch();
      return null;
    }, [debouncedQuery.value, isSearching.value]);

    if (authState.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final user = authState.valueOrNull;
    if (user == null) {
      return const Scaffold(
        body: Center(child: Text('Please login to continue')),
      );
    }

    final conversationsAsync = ref.watch(conversationsProvider);
    final isActiveSearch = isSearching.value && debouncedQuery.value.length >= ChatConstants.searchMinQueryLength;

    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => context.push('/profile'),
            child: AppAvatar(
              url: user.profilePhotoUrl,
              name: user.fullName,
              size: 32,
            ),
          ),
        ),
        title: isSearching.value
            ? TextField(
                controller: searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search chats, people, messages...',
                  border: InputBorder.none,
                ),
              )
            : const Text('Chats', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(isSearching.value ? Icons.close : Icons.search),
            onPressed: () {
              isSearching.value = !isSearching.value;
              if (!isSearching.value) {
                searchController.clear();
                debouncedQuery.value = '';
                memberResults.value = [];
                messageHits.value = [];
              }
            },
          ),
          PopupMenuButton(
            icon: const Icon(Icons.more_vert),
            itemBuilder: (context) => [
              const PopupMenuItem(value: 'new_group', child: Text('New group')),
              const PopupMenuItem(value: 'settings', child: Text('Settings')),
              const PopupMenuItem(value: 'logout', child: Text('Logout')),
            ],
            onSelected: (val) {
              if (val == 'new_group') {
                context.push('/create-group');
              } else if (val == 'settings') {
                context.push('/settings');
              } else if (val == 'logout') {
                ref.read(authStateProvider.notifier).logout();
              }
            },
          ),
        ],
      ),
      body: conversationsAsync.when(
        data: (conversations) {
          final filteredConversations = conversations
              .where((c) => c.type == 'direct')
              .where((c) {
                if (!isActiveSearch) return true;
                final query = debouncedQuery.value.toLowerCase();
                final name = c.getDisplayName(user.id).toLowerCase();
                final lastMsg = c.lastMessage?.preview?.toLowerCase() ?? '';
                return name.contains(query) || lastMsg.contains(query);
              })
              .toList();

          if (isActiveSearch) {
            return _SearchResultsBody(
              chatResults: filteredConversations,
              memberResults: memberResults.value,
              messageHits: messageHits.value,
              loading: searchLoading.value,
              currentUserId: user.id,
              onClearSearch: () {
                isSearching.value = false;
                searchController.clear();
                debouncedQuery.value = '';
              },
            );
          }

          if (filteredConversations.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.chat_bubble_outline, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  Text(
                    'No conversations yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600], fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the button below to start chatting',
                    style: TextStyle(color: Colors.grey[500]),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(conversationsProvider.notifier).fetch(),
            child: ListView.separated(
              itemCount: filteredConversations.length,
              separatorBuilder: (context, index) => const Divider(indent: 85, height: 1),
              itemBuilder: (context, index) {
                final conversation = filteredConversations[index];
                return _ConversationTile(
                  conversation: conversation,
                  currentUserId: user.id,
                );
              },
            ),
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
                  onPressed: () => ref.read(conversationsProvider.notifier).fetch(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/home'),
        child: const Icon(Icons.add_comment),
      ),
    );
  }
}

class _SearchResultsBody extends ConsumerWidget {
  final List<Conversation> chatResults;
  final List<User> memberResults;
  final List<MessageGlobalSearchHit> messageHits;
  final bool loading;
  final String currentUserId;
  final VoidCallback onClearSearch;

  const _SearchResultsBody({
    required this.chatResults,
    required this.memberResults,
    required this.messageHits,
    required this.loading,
    required this.currentUserId,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final empty = chatResults.isEmpty && memberResults.isEmpty && messageHits.isEmpty;
    if (empty) {
      return const Center(child: Text('No results found'));
    }

    return ListView(
      children: [
        if (memberResults.isNotEmpty) ...[
          _sectionHeader('People'),
          ...memberResults.map((m) => ListTile(
                leading: AppAvatar(url: m.profilePhotoUrl, name: m.fullName, size: 40),
                title: Text(m.fullName),
                subtitle: Text(m.email ?? ''),
                onTap: () async {
                  onClearSearch();
                  try {
                    final convo = await ref.read(conversationRepositoryProvider).getDirectConversation(m.id);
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
              )),
        ],
        if (chatResults.isNotEmpty) ...[
          _sectionHeader('Chats'),
          ...chatResults.map((c) => _ConversationTile(conversation: c, currentUserId: currentUserId)),
        ],
        if (messageHits.isNotEmpty) ...[
          _sectionHeader('Messages'),
          ...messageHits.map((hit) => ListTile(
                leading: AppAvatar(
                  url: hit.conversation.avatarUrl ?? hit.conversation.peer?.profilePhotoUrl,
                  name: hit.conversation.displayName(currentUserId),
                  size: 40,
                ),
                title: Text(hit.conversation.displayName(currentUserId)),
                subtitle: Text(hit.snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
                onTap: () {
                  onClearSearch();
                  context.push('/chat/${hit.conversation.id}?highlight=${hit.message.id}');
                },
              )),
        ],
      ],
    );
  }

  Widget _sectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[600]),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  final Conversation conversation;
  final String currentUserId;

  const _ConversationTile({
    required this.conversation,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final lastMessage = conversation.lastMessage;
    final timeStr = lastMessage != null ? _formatDateTime(lastMessage.sentAt) : '';
    final isMe = lastMessage?.senderId == currentUserId;

    bool isRead = false;
    bool isDelivered = false;

    if (isMe && lastMessage != null) {
      final others = conversation.participants.where((p) => p.userId != currentUserId);
      if (others.isNotEmpty) {
        isRead = others.every((p) => p.lastReadAt != null && p.lastReadAt!.isAfter(lastMessage.sentAt.subtract(const Duration(seconds: 1))));
        isDelivered = others.every((p) => p.lastDeliveredAt != null && p.lastDeliveredAt!.isAfter(lastMessage.sentAt.subtract(const Duration(seconds: 1))));
      }
    }

    return ListTile(
      onTap: () => context.push('/chat/${conversation.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Hero(
        tag: 'avatar_${conversation.id}',
        child: AppAvatar(
          url: conversation.avatarUrl,
          name: conversation.getDisplayName(currentUserId),
          size: 56,
          isOnline: conversation.isOnlineStatus(currentUserId),
        ),
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              conversation.getDisplayName(currentUserId),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          Text(
            timeStr,
            style: TextStyle(
              fontSize: 12,
              color: conversation.unreadCount > 0
                  ? Theme.of(context).colorScheme.primary
                  : Colors.grey[600],
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4.0),
        child: Row(
          children: [
            if (isMe && lastMessage != null) ...[
              Icon(
                isRead ? Icons.done_all : (isDelivered ? Icons.done_all : Icons.done),
                size: 16,
                color: isRead ? Colors.blue[400] : Colors.grey[400],
              ),
              const SizedBox(width: 4),
            ],
            Expanded(
              child: Text(
                lastMessage?.preview ?? 'No messages yet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ),
            if (conversation.unreadCount > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${conversation.unreadCount}',
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final date = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (date == today) {
      return '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    } else if (today.difference(date).inDays == 1) {
      return 'Yesterday';
    }
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
