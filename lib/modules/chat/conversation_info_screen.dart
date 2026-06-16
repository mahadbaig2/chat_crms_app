import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/app_avatar.dart';
import '../../core/utils/error_utils.dart';
import '../../widgets/user_profile_sheet.dart';
import '../../widgets/conversation_media_panel.dart';
import '../../core/constants/chat_constants.dart';
import '../../models/conversation.dart';
import '../../models/message.dart';

class ConversationInfoScreen extends HookConsumerWidget {
  final String conversationId;

  const ConversationInfoScreen({super.key, required this.conversationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final myId = authState.valueOrNull?.id;
    final conversationsAsync = ref.watch(conversationsProvider);
    final isSearching = useState(false);
    final searchController = useTextEditingController();
    final searchQuery = useState('');
    
    return conversationsAsync.when(
      data: (conversations) {
        final conversation = conversations.firstWhere(
          (c) => c.id == conversationId,
          orElse: () => Conversation(id: conversationId, type: 'direct'),
        );
        
        final isGroup = conversation.type == 'group';
        final title = conversation.getDisplayName(myId);
        final myParticipant = conversation.participants.firstWhere((p) => p.userId == myId, orElse: () => conversation.participants.first);
        final isAdmin = myParticipant.role == 'admin' || myParticipant.role == 'owner';

        if (isSearching.value) {
          return _SearchMessagesScreen(
            conversationId: conversationId,
            onClose: () => isSearching.value = false,
          );
        }
        
        return Scaffold(
          backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B141A) : Colors.grey[100],
          appBar: AppBar(
            title: Text(isGroup ? 'Group info' : 'Contact info'),
            backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : null,
            actions: [
              IconButton(
                icon: const Icon(Icons.search),
                onPressed: () => isSearching.value = true,
              ),
            ],
          ),
          body: SingleChildScrollView(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Column(
                    children: [
                      Hero(
                        tag: 'avatar_$conversationId',
                        child: AppAvatar(
                          url: conversation.avatarUrl,
                          name: title,
                          size: 120,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        title,
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      if (isGroup) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Group · ${conversation.participants.length} members',
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.perm_media_outlined),
                        title: const Text('Media, links and docs'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _SharedMediaScreen(conversationId: conversationId),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                
                if (isGroup) ...[
                  Container(
                    color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            '${conversation.participants.length} members',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                        if (isAdmin)
                          ListTile(
                            leading: CircleAvatar(
                              backgroundColor: Theme.of(context).colorScheme.primary,
                              child: const Icon(Icons.person_add, color: Colors.white),
                            ),
                            title: const Text('Add members'),
                            onTap: () => _showAddMemberDialog(context, ref, conversation),
                          ),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: conversation.participants.length,
                          itemBuilder: (context, index) {
                            final p = conversation.participants[index];
                            final isMe = p.userId == myId;
                            
                            return ListTile(
                              leading: AppAvatar(
                                url: p.profilePhotoUrl,
                                name: p.fullName,
                                size: 40,
                              ),
                              title: Text(
                                p.fullName + (isMe ? ' (you)' : ''),
                                style: const TextStyle(fontWeight: FontWeight.w500),
                              ),
                              subtitle: Text(p.role),
                              onTap: () {
                                UserProfileSheet.show(
                                  context,
                                  participant: p,
                                  myId: myId,
                                  onMessage: isMe
                                      ? null
                                      : () async {
                                          try {
                                            final convo = await ref
                                                .read(conversationRepositoryProvider)
                                                .getDirectConversation(p.userId);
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
                              },
                              trailing: isAdmin && !isMe ? IconButton(
                                icon: const Icon(Icons.person_remove_outlined, size: 20, color: Colors.red),
                                onPressed: () => _showRemoveMemberDialog(context, ref, conversation, p),
                              ) : (isMe ? null : Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  border: Border.all(color: Colors.grey[400]!),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  p.role.toUpperCase(),
                                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                                ),
                              )),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
                    child: ListTile(
                      leading: const Icon(Icons.exit_to_app, color: Colors.red),
                      title: const Text('Leave group', style: TextStyle(color: Colors.red)),
                      onTap: () => _showLeaveDialog(context, ref, conversation),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF1F2C34) : Colors.white,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'About and phone number',
                          style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Hey there! I am using Chat CRM.',
                          style: TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'May 13, 2026',
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (err, st) => Scaffold(body: Center(child: Text(ErrorUtils.formatError(err)))),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: Colors.grey.withOpacity(0.05),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  void _showAddMemberDialog(BuildContext context, WidgetRef ref, Conversation conversation) {
    final membersAsync = ref.watch(workspaceMembersProvider);
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add members'),
        content: SizedBox(
          width: double.maxFinite,
          child: membersAsync.when(
            data: (members) {
              final currentMemberIds = conversation.participants.map((p) => p.userId).toSet();
              final availableMembers = members.where((m) => !currentMemberIds.contains(m.id)).toList();
              
              if (availableMembers.isEmpty) {
                return const Text('No more members to add');
              }

              return ListView.builder(
                shrinkWrap: true,
                itemCount: availableMembers.length,
                itemBuilder: (context, index) {
                  final member = availableMembers[index];
                  return ListTile(
                    leading: AppAvatar(url: member.profilePhotoUrl, name: member.fullName, size: 30),
                    title: Text(member.fullName),
                    onTap: () async {
                      try {
                        await ref.read(conversationRepositoryProvider).addMember(conversation.id, member.id);
                        await ref.read(conversationsProvider.notifier).fetch();
                        if (context.mounted) {
                          Navigator.pop(context);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Member added successfully')),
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
                  );
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, st) => Text(ErrorUtils.formatError(err)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
        ],
      ),
    );
  }

  void _showRemoveMemberDialog(BuildContext context, WidgetRef ref, Conversation conversation, ConversationParticipant participant) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove from group?'),
        content: Text('Remove ${participant.fullName} from "${conversation.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(
            onPressed: () async {
              try {
                await ref.read(conversationRepositoryProvider).removeMember(conversation.id, participant.userId);
                await ref.read(conversationsProvider.notifier).fetch();
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ErrorUtils.formatError(e))),
                  );
                }
              }
            },
            child: const Text('REMOVE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showLeaveDialog(BuildContext context, WidgetRef ref, Conversation conversation) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave group?'),
        content: Text('Are you sure you want to leave "${conversation.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await ref.read(conversationRepositoryProvider).leaveGroup(conversation.id);
                if (context.mounted) {
                  Navigator.pop(context); // Close dialog
                  context.go('/'); // Go to chat list
                }
              } catch (e) {
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(ErrorUtils.formatError(e))),
                  );
                }
              }
            },
            child: const Text('LEAVE', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}

class _SearchMessagesScreen extends HookConsumerWidget {
  final String conversationId;
  final VoidCallback onClose;

  const _SearchMessagesScreen({
    required this.conversationId,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchController = useTextEditingController();
    final debouncedQuery = useState('');
    final results = useState<List<Message>>([]);
    final isLoading = useState(false);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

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
          results.value = [];
          isLoading.value = false;
          return;
        }
        isLoading.value = true;
        try {
          final hits = await ref.read(messageRepositoryProvider).searchInConversation(conversationId, q);
          results.value = hits;
        } catch (_) {
          results.value = [];
        } finally {
          isLoading.value = false;
        }
      }
      runSearch();
      return null;
    }, [debouncedQuery.value, conversationId]);

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0B141A) : Colors.grey[100],
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onClose,
        ),
        title: TextField(
          controller: searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search messages...',
            border: InputBorder.none,
          ),
        ),
        backgroundColor: isDarkMode ? const Color(0xFF1F2C34) : null,
      ),
      body: Builder(
        builder: (context) {
          if (debouncedQuery.value.length < ChatConstants.searchMinQueryLength) {
            return Center(
              child: Text(
                'Type at least ${ChatConstants.searchMinQueryLength} characters',
                style: TextStyle(color: Colors.grey[600]),
              ),
            );
          }
          if (isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }
          if (results.value.isEmpty) {
            return const Center(child: Text('No results found'));
          }
          return ListView.separated(
            itemCount: results.value.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final m = results.value[index];
              return ListTile(
                title: Text(m.content ?? '[attachment]'),
                subtitle: Text(DateFormat.yMMMd().add_Hm().format(m.sentAt)),
                onTap: () {
                  onClose();
                  context.pop();
                  context.push('/chat/$conversationId?highlight=${m.id}');
                },
              );
            },
          );
        },
      ),
    );
  }
}

class _SharedMediaScreen extends StatelessWidget {
  final String conversationId;

  const _SharedMediaScreen({required this.conversationId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Media, links and docs')),
      body: ConversationMediaPanel(conversationId: conversationId),
    );
  }
}
