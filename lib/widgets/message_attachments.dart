import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:video_player/video_player.dart';
import '../core/utils/media_url_utils.dart';
import '../models/message.dart';
import 'document_preview_screen.dart';

class MessageAttachmentsView extends StatelessWidget {
  final List<MessageAttachment> attachments;
  final bool isMe;

  const MessageAttachmentsView({
    super.key,
    required this.attachments,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    if (attachments.isEmpty) return const SizedBox.shrink();

    final media = attachments.where((a) {
      return a.mimeType.startsWith('image/') || a.mimeType.startsWith('video/');
    }).toList();
    final docs = attachments.where((a) {
      return !a.mimeType.startsWith('image/') && !a.mimeType.startsWith('video/');
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (media.isNotEmpty) _MediaGrid(items: media, isMe: isMe),
        if (docs.isNotEmpty)
          ...docs.map((d) => _DocumentTile(attachment: d, isMe: isMe)),
      ],
    );
  }
}

class _MediaGrid extends StatelessWidget {
  final List<MessageAttachment> items;
  final bool isMe;

  const _MediaGrid({required this.items, required this.isMe});

  @override
  Widget build(BuildContext context) {
    if (items.length == 1) {
      final item = items.first;
      if (item.mimeType.startsWith('video/')) {
        return _VideoAttachment(attachment: item, isMe: isMe);
      }
      return _ImageAttachment(attachment: item);
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: items.map((item) {
        final size = items.length <= 4 ? 120.0 : 90.0;
        if (item.mimeType.startsWith('video/')) {
          return SizedBox(
            width: size,
            height: size,
            child: _VideoAttachment(attachment: item, isMe: isMe, compact: true),
          );
        }
        return SizedBox(
          width: size,
          height: size,
          child: _ImageAttachment(attachment: item, compact: true),
        );
      }).toList(),
    );
  }
}

class _ImageAttachment extends StatelessWidget {
  final MessageAttachment attachment;
  final bool compact;

  const _ImageAttachment({required this.attachment, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final url = fixMediaUrl(attachment.fileUrl);
    final image = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        width: compact ? double.infinity : 240,
        height: compact ? double.infinity : 240,
        placeholder: (context, _) => Container(
          color: Colors.black12,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        errorWidget: (context, _, __) => Container(
          color: Colors.black12,
          child: const Icon(Icons.broken_image),
        ),
      ),
    );

    return GestureDetector(
      onTap: () => _openFullscreenImage(context, url),
      child: image,
    );
  }

  void _openFullscreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: EdgeInsets.zero,
        child: Stack(
          children: [
            InteractiveViewer(
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                width: double.infinity,
                height: double.infinity,
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoAttachment extends HookWidget {
  final MessageAttachment attachment;
  final bool isMe;
  final bool compact;

  const _VideoAttachment({
    required this.attachment,
    required this.isMe,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final url = fixMediaUrl(attachment.fileUrl);
    final controller = useMemoized(() => VideoPlayerController.networkUrl(Uri.parse(url)));
    final initialized = useState(false);
    final chewie = useState<ChewieController?>(null);

    useEffect(() {
      controller.initialize().then((_) {
        initialized.value = true;
        chewie.value = ChewieController(
          videoPlayerController: controller,
          autoPlay: false,
          looping: false,
          showControls: !compact,
          aspectRatio: controller.value.aspectRatio,
        );
      });
      return () {
        chewie.value?.dispose();
        controller.dispose();
      };
    }, [controller]);

    if (!initialized.value || chewie.value == null) {
      return Container(
        width: compact ? double.infinity : 240,
        height: compact ? double.infinity : 180,
        decoration: BoxDecoration(
          color: Colors.black26,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        width: compact ? double.infinity : 240,
        height: compact ? double.infinity : 180,
        child: Chewie(controller: chewie.value!),
      ),
    );
  }
}

class _DocumentTile extends StatelessWidget {
  final MessageAttachment attachment;
  final bool isMe;

  const _DocumentTile({required this.attachment, required this.isMe});

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final url = fixMediaUrl(attachment.fileUrl);
    final ext = attachment.fileName.split('.').last.toUpperCase();

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => DocumentPreviewScreen(attachment: attachment),
          ),
        );
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        margin: const EdgeInsets.only(top: 4),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.black.withValues(alpha: 0.12)
              : (isDarkMode ? Colors.white10 : Colors.grey[100]),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: Colors.purple.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                child: Text(
                  ext.length <= 4 ? ext : 'DOC',
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.purple),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    attachment.fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: isMe ? Colors.white : (isDarkMode ? Colors.white : Colors.black87),
                    ),
                  ),
                  Text(
                    _formatSize(attachment.fileSize),
                    style: TextStyle(
                      fontSize: 11,
                      color: isMe ? Colors.white70 : Colors.grey[600],
                    ),
                  ),
                ],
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
