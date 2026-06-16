import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import '../../providers/chat_provider.dart';
import '../../core/utils/error_utils.dart';

class MessageInfoScreen extends ConsumerWidget {
  final String messageId;

  const MessageInfoScreen({super.key, required this.messageId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final messageRepository = ref.watch(messageRepositoryProvider);
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0B141A) : const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Message info'),
        backgroundColor: isDarkMode ? const Color(0xFF1F2C34) : null,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: messageRepository.getMessageDetails(messageId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(ErrorUtils.formatError(snapshot.error!)),
            );
          }

          final data = snapshot.data!;
          final message = data['message'];
          final deliveredTo = data['delivered_to'] as List;
          final readBy = data['read_by'] as List;

          return ListView(
            children: [
              // Message Preview (simplified)
              Container(
                padding: const EdgeInsets.all(16),
                color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
                child: Text(
                  message['body'] ?? (message['deleted_at'] != null ? 'This message was deleted' : ''),
                  style: TextStyle(
                    fontSize: 16,
                    color: isDarkMode ? Colors.white : Colors.black87,
                    fontStyle: message['body'] == null ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              if (readBy.isNotEmpty) ...[
                _buildSectionHeader('READ BY'),
                ...readBy.map((r) => _buildStatusTile(
                      context,
                      r['full_name'],
                      r['read_at'],
                      Icons.done_all,
                      Colors.blue,
                    )),
                const SizedBox(height: 16),
              ],

              if (deliveredTo.isNotEmpty) ...[
                _buildSectionHeader('DELIVERED TO'),
                ...deliveredTo.map((d) => _buildStatusTile(
                      context,
                      d['full_name'],
                      d['delivered_at'],
                      Icons.done_all,
                      Colors.grey,
                    )),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildStatusTile(
    BuildContext context,
    String name,
    String? timestamp,
    IconData icon,
    Color iconColor,
  ) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final time = timestamp != null ? DateFormat.Hm().format(DateTime.parse(timestamp)) : 'Pending';
    final date = timestamp != null ? DateFormat.yMd().format(DateTime.parse(timestamp)) : '';

    return Container(
      color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
      child: ListTile(
        leading: Icon(icon, color: iconColor, size: 20),
        title: Text(name),
        subtitle: Text(timestamp != null ? '$date $time' : 'Not yet'),
      ),
    );
  }
}
