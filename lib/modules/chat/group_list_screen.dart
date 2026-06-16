import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../models/conversation.dart';
import '../../models/search_hit.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_avatar.dart';
import '../../core/utils/error_utils.dart';
import '../../core/constants/chat_constants.dart';

class GroupListScreen extends HookConsumerWidget {
  const GroupListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final conversationsAsync = ref.watch(conversationsProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final searchController = useTextEditingController();
    final isSearching = useState(false);
    final debouncedQuery = useState('');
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
          messageHits.value = [];
          return;
        }
        searchLoading.value = true;
        try {
          messageHits.value = await ref.read(messageRepositoryProvider).searchGlobal(q, type: 'group');
        } catch (_) {
          messageHits.value = [];
        } finally {
          searchLoading.value = false;
        }
      }
      if (isSearching.value) runSearch();
      return null;
    }, [debouncedQuery.value, isSearching.value]);

    final isActiveSearch = isSearching.value && debouncedQuery.value.length >= ChatConstants.searchMinQueryLength;

    return Scaffold(
      appBar: AppBar(
        title: isSearching.value
            ? TextField(
                controller: searchController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search groups and messages...',
                  border: InputBorder.none,
                ),
              )
            : const Text('Groups', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(isSearching.value ? Icons.close : Icons.search),
            onPressed: () {
              isSearching.value = !isSearching.value;
              if (!isSearching.value) {
                searchController.clear();
                debouncedQuery.value = '';
                messageHits.value = [];
              }
            },
          ),
        ],
      ),
      body: conversationsAsync.when(
        data: (conversations) {
          final groups = conversations.where((c) => c.type == 'group').where((c) {
            if (!isActiveSearch) return true;
            final q = debouncedQuery.value.toLowerCase();
            final title = c.getDisplayName(user?.id).toLowerCase();
            final preview = c.lastMessage?.preview?.toLowerCase() ?? '';
            return title.contains(q) || preview.contains(q);
          }).toList();

          if (isActiveSearch) {
            if (searchLoading.value) {
              return const Center(child: CircularProgressIndicator());
            }
            if (groups.isEmpty && messageHits.value.isEmpty) {
              return const Center(child: Text('No results found'));
            }
            return ListView(
              children: [
                if (groups.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text('Groups', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                  ),
                  ...groups.map((group) => _GroupTile(group: group, user: user)),
                ],
                if (messageHits.value.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text('Messages', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.grey[600])),
                  ),
                  ...messageHits.value.map((hit) => ListTile(
                        leading: AppAvatar(
                          url: hit.conversation.avatarUrl,
                          name: hit.conversation.displayName(user?.id),
                          size: 40,
                        ),
                        title: Text(hit.conversation.displayName(user?.id)),
                        subtitle: Text(hit.snippet, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onTap: () {
                          isSearching.value = false;
                          searchController.clear();
                          context.push('/chat/${hit.conversation.id}?highlight=${hit.message.id}');
                        },
                      )),
                ],
              ],
            );
          }

          if (groups.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.group_outlined, size: 80, color: Colors.grey[400]),
                  const SizedBox(height: 16),
                  const Text('No groups yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => ref.read(conversationsProvider.notifier).fetch(),
            child: ListView.separated(
              itemCount: groups.length,
              separatorBuilder: (context, index) => const Divider(indent: 85, height: 1),
              itemBuilder: (context, index) => _GroupTile(group: groups[index], user: user),
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, st) => Center(child: Text(ErrorUtils.formatError(err))),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/create-group'),
        child: const Icon(Icons.group_add),
      ),
    );
  }
}

class _GroupTile extends StatelessWidget {
  final Conversation group;
  final dynamic user;

  const _GroupTile({required this.group, this.user});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => context.push('/chat/${group.id}'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: AppAvatar(
        url: group.avatarUrl,
        name: group.getDisplayName(user?.id),
        size: 56,
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    group.getDisplayName(user?.id),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.groups, size: 14, color: Colors.grey[600]),
                Text(' · ${group.participants.length}', style: TextStyle(fontSize: 14, color: Colors.grey[600])),
              ],
            ),
          ),
          if (group.lastMessage != null)
            Text(
              _formatDateTime(group.lastMessage!.sentAt),
              style: TextStyle(
                fontSize: 12,
                color: group.unreadCount > 0 ? Theme.of(context).colorScheme.primary : Colors.grey[600],
              ),
            ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(
                group.lastMessage?.preview ?? 'No messages yet',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey[600], fontSize: 14),
              ),
            ),
            if (group.unreadCount > 0)
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${group.unreadCount}',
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
    }
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }
}
