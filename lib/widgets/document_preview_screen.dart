import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfx/pdfx.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/utils/media_url_utils.dart';
import '../models/message.dart';

/// Downloads and previews documents (PDF in-app, others via system viewer).
class DocumentPreviewScreen extends StatefulWidget {
  final MessageAttachment attachment;

  const DocumentPreviewScreen({super.key, required this.attachment});

  @override
  State<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends State<DocumentPreviewScreen> {
  String? _localPath;
  String? _error;
  bool _loading = true;
  PdfController? _pdfController;

  @override
  void initState() {
    super.initState();
    _download();
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  Future<void> _download() async {
    try {
      final url = fixMediaUrl(widget.attachment.fileUrl);
      final dir = await getTemporaryDirectory();
      final safeName = widget.attachment.fileName.replaceAll(RegExp(r'[^\w.\-]'), '_');
      final file = File('${dir.path}/$safeName');

      if (!await file.exists() || await file.length() == 0) {
        await Dio().download(url, file.path);
      }

      if (!mounted) return;
      setState(() {
        _localPath = file.path;
        _loading = false;
      });

      if (_isPdf) {
        _pdfController = PdfController(document: PdfDocument.openFile(file.path));
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  bool get _isPdf {
    final mime = widget.attachment.mimeType.toLowerCase();
    final name = widget.attachment.fileName.toLowerCase();
    return mime.contains('pdf') || name.endsWith('.pdf');
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<void> _openExternally() async {
    if (_localPath != null) {
      await OpenFilex.open(_localPath!);
      return;
    }
    final url = Uri.parse(fixMediaUrl(widget.attachment.fileUrl));
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDarkMode ? const Color(0xFF0B141A) : Colors.grey[100],
      appBar: AppBar(
        title: Text(
          widget.attachment.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.open_in_new),
            tooltip: 'Open externally',
            onPressed: _openExternally,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: isDarkMode ? const Color(0xFF1F2C34) : Colors.white,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.insert_drive_file, color: Colors.purple),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.attachment.fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.attachment.mimeType} · ${_formatSize(widget.attachment.fileSize)}',
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
                              const SizedBox(height: 12),
                              Text(_error!, textAlign: TextAlign.center),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: _openExternally,
                                child: const Text('Open externally'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _isPdf && _pdfController != null
                        ? PdfView(
                            controller: _pdfController!,
                            scrollDirection: Axis.vertical,
                          )
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.description_outlined, size: 64),
                                const SizedBox(height: 12),
                                const Text('Preview not available for this file type'),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _openExternally,
                                  child: const Text('Open with another app'),
                                ),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
