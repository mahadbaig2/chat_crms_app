import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/utils/media_url_utils.dart';
import '../models/message.dart';
import '../providers/chat_provider.dart';
import 'document_preview_screen.dart';

enum MediaTab { images, videos, documents, links }

/// WhatsApp-style shared media panel for a conversation.
class ConversationMediaPanel extends HookConsumerWidget {
  final String conversationId;

  const ConversationMediaPanel({super.key, required this.conversationId});

  static final _urlPattern = RegExp(r'https?://[^\s<>"]+', caseSensitive: false);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(MediaTab.images);
    final messagesAsync = ref.watch(messagesProvider(conversationId));
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return messagesAsync.when(
      data: (messages) {
        final visible = messages.where((m) => !m.isDeleted).toList();

        final images = <MessageAttachment>[];
        final videos = <MessageAttachment>[];
        final documents = <MessageAttachment>[];
        final links = <_LinkItem>[];

        for (final m in visible) {
          for (final a in m.attachments) {
            if (a.mimeType.startsWith('image/')) {
              images.add(a);
            } else if (a.mimeType.startsWith('video/')) {
              videos.add(a);
            } else {
              documents.add(a);
            }
          }
          final body = m.content;
          if (body != null) {
            for (final match in _urlPattern.allMatches(body)) {
              links.add(_LinkItem(url: match.group(0)!, sentAt: m.sentAt));
            }
          }
        }

        final counts = {
          MediaTab.images: images.length,
          MediaTab.videos: videos.length,
          MediaTab.documents: documents.length,
          MediaTab.links: links.length,
        };

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: MediaTab.values.map((t) {
                  final selected = tab.value == t;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('${_label(t)} (${counts[t] ?? 0})'),
                      selected: selected,
                      onSelected: (_) => tab.value = t,
                    ),
                  );
                }).toList(),
              ),
            ),
            Expanded(
              child: _buildTabContent(
                context,
                tab.value,
                images: images,
                videos: videos,
                documents: documents,
                links: links,
                isDarkMode: isDarkMode,
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('$e')),
    );
  }

  String _label(MediaTab tab) {
    switch (tab) {
      case MediaTab.images:
        return 'Images';
      case MediaTab.videos:
        return 'Videos';
      case MediaTab.documents:
        return 'Docs';
      case MediaTab.links:
        return 'Links';
    }
  }

  Widget _buildTabContent(
    BuildContext context,
    MediaTab tab, {
    required List<MessageAttachment> images,
    required List<MessageAttachment> videos,
    required List<MessageAttachment> documents,
    required List<_LinkItem> links,
    required bool isDarkMode,
  }) {
    switch (tab) {
      case MediaTab.images:
        if (images.isEmpty) return _empty('No images shared yet');
        return GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: images.length,
          itemBuilder: (context, i) {
            final item = images[i];
            return GestureDetector(
              onTap: () => _openImage(context, fixMediaUrl(item.fileUrl)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: CachedNetworkImage(
                  imageUrl: fixMediaUrl(item.fileUrl),
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        );
      case MediaTab.videos:
        if (videos.isEmpty) return _empty('No videos shared yet');
        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: videos.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (context, i) {
            final item = videos[i];
            return ListTile(
              leading: const Icon(Icons.videocam),
              title: Text(item.fileName, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text(_formatSize(item.fileSize)),
              onTap: () => launchUrl(Uri.parse(fixMediaUrl(item.fileUrl)), mode: LaunchMode.externalApplication),
            );
          },
        );
      case MediaTab.documents:
        if (documents.isEmpty) return _empty('No documents shared yet');
        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: documents.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final item = documents[i];
            return ListTile(
              leading: const Icon(Icons.insert_drive_file, color: Colors.purple),
              title: Text(item.fileName, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text('${item.mimeType} · ${_formatSize(item.fileSize)}'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => DocumentPreviewScreen(attachment: item),
                ),
              ),
            );
          },
        );
      case MediaTab.links:
        if (links.isEmpty) return _empty('No links shared yet');
        return ListView.separated(
          padding: const EdgeInsets.all(8),
          itemCount: links.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, i) {
            final item = links[i];
            return ListTile(
              leading: const Icon(Icons.link),
              title: Text(item.url, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(DateFormat.yMMMd().add_Hm().format(item.sentAt)),
              onTap: () => launchUrl(Uri.parse(item.url), mode: LaunchMode.externalApplication),
            );
          },
        );
    }
  }

  Widget _empty(String text) {
    return Center(
      child: Text(text, style: TextStyle(color: Colors.grey[600])),
    );
  }

  void _openImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}

class _LinkItem {
  final String url;
  final DateTime sentAt;
  const _LinkItem({required this.url, required this.sentAt});
}
