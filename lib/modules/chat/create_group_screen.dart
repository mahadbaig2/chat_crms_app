import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/app_avatar.dart';
import '../../core/utils/error_utils.dart';

class CreateGroupScreen extends HookConsumerWidget {
  const CreateGroupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(workspaceMembersProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final selectedMembers = useState<Set<String>>({});
    final titleController = useTextEditingController();
    final searchQuery = useState('');
    final isLoading = useState(false);

    void handleCreate() async {
      if (titleController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a group title')),
        );
        return;
      }
      if (selectedMembers.value.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select at least one member')),
        );
        return;
      }

      isLoading.value = true;
      try {
        final convo = await ref.read(conversationRepositoryProvider).createGroupConversation(
          titleController.text.trim(),
          selectedMembers.value.toList(),
        );
        if (context.mounted) {
          context.pushReplacement('/chat/${convo.id}');
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(ErrorUtils.formatError(e))),
          );
        }
      } finally {
        if (context.mounted) {
          isLoading.value = false;
        }
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Group', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (isLoading.value)
            const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator(strokeWidth: 2)))
          else
            TextButton(
              onPressed: handleCreate,
              child: const Text('CREATE', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Group Title',
                hintText: 'Enter group name',
                prefixIcon: Icon(Icons.group),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: TextField(
              onChanged: (val) => searchQuery.value = val,
              decoration: InputDecoration(
                hintText: 'Search workspace members...',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white.withOpacity(0.05)
                    : Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: membersAsync.when(
              data: (members) {
                final filteredMembers = members
                    .where((m) => m.id != user?.id)
                    .where((m) =>
                        m.fullName.toLowerCase().contains(searchQuery.value.toLowerCase()) ||
                        (m.email?.toLowerCase().contains(searchQuery.value.toLowerCase()) ?? false))
                    .toList();

                if (filteredMembers.isEmpty) {
                  return Center(
                    child: Text(
                      searchQuery.value.isEmpty ? 'No members in this workspace' : 'No members match your search',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  );
                }

                return ListView.separated(
                  itemCount: filteredMembers.length,
                  separatorBuilder: (context, index) => const Divider(indent: 72, height: 1),
                  itemBuilder: (context, index) {
                    final member = filteredMembers[index];
                    final isSelected = selectedMembers.value.contains(member.id);
                    return CheckboxListTile(
                      value: isSelected,
                      onChanged: (val) {
                        final next = Set<String>.from(selectedMembers.value);
                        if (val == true) {
                          next.add(member.id);
                        } else {
                          next.remove(member.id);
                        }
                        selectedMembers.value = next;
                      },
                      secondary: AppAvatar(url: member.profilePhotoUrl, name: member.fullName, size: 40),
                      title: Row(
                        children: [
                          Expanded(child: Text(member.fullName)),
                          if (member.role != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                member.role!.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ),
                        ],
                      ),
                      subtitle: Text(member.email ?? member.phoneNumber ?? ''),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (err, st) => Center(child: Text(ErrorUtils.formatError(err))),
            ),
          ),
        ],
      ),
    );
  }
}
