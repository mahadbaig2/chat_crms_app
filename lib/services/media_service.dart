import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as p;
import 'package:http_parser/http_parser.dart';
import '../core/constants/api_constants.dart';
import '../core/utils/media_url_utils.dart';

class VoiceUploadResult {
  final String url;
  final String mimeType;
  final int sizeBytes;
  final int durationMs;

  const VoiceUploadResult({
    required this.url,
    required this.mimeType,
    required this.sizeBytes,
    required this.durationMs,
  });

  Map<String, dynamic> toVoiceMetadata() => {
        'voice': {
          'url': url,
          'mime_type': mimeType,
          'size_bytes': sizeBytes,
          'duration_ms': durationMs,
        },
      };
}

class FileUploadResult {
  final String fileUrl;
  final String fileName;
  final String mimeType;
  final int fileSize;
  final String? thumbnailUrl;

  const FileUploadResult({
    required this.fileUrl,
    required this.fileName,
    required this.mimeType,
    required this.fileSize,
    this.thumbnailUrl,
  });

  factory FileUploadResult.fromJson(Map<String, dynamic> json) {
    return FileUploadResult(
      fileUrl: fixMediaUrl(json['file_url'] as String),
      fileName: json['file_name'] as String? ?? 'file',
      mimeType: json['mime_type'] as String? ?? 'application/octet-stream',
      fileSize: json['file_size'] as int? ?? 0,
      thumbnailUrl: json['thumbnail_url'] != null
          ? fixMediaUrl(json['thumbnail_url'] as String)
          : null,
    );
  }

  Map<String, dynamic> toAttachmentPayload() => {
        'file_url': fileUrl,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_size': fileSize,
        if (thumbnailUrl != null) 'thumbnail_url': thumbnailUrl,
      };

  String get messageType {
    if (mimeType.startsWith('image/')) return 'image';
    return 'file';
  }
}

class MediaService {
  final Dio _dio;

  MediaService(this._dio);

  String _resolveFileName(XFile file) {
    if (file.name.isNotEmpty) return file.name;
    if (file.path.isNotEmpty) return p.basename(file.path);
    return 'upload_${DateTime.now().millisecondsSinceEpoch}.bin';
  }

  (String type, String subtype) _mimeParts(String fileName) {
    final extension = p.extension(fileName).replaceFirst('.', '').toLowerCase();
    if (['jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'heif'].contains(extension)) {
      return ('image', extension == 'jpg' ? 'jpeg' : extension);
    }
    if (['mp4', 'mov', 'avi', 'mkv', '3gp'].contains(extension)) {
      return ('video', extension == 'mov' ? 'quicktime' : 'mp4');
    }
    if (['mp3', 'wav', 'm4a', 'aac'].contains(extension)) {
      return ('audio', extension == 'm4a' ? 'mp4' : extension);
    }
    if (extension == 'pdf') return ('application', 'pdf');
    return ('application', 'octet-stream');
  }

  Future<FileUploadResult> uploadFile(XFile file) async {
    final fileName = _resolveFileName(file);
    final (type, subtype) = _mimeParts(fileName);
    final formData = FormData();

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      formData.files.add(MapEntry(
        'files',
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: MediaType(type, subtype),
        ),
      ));
    } else {
      final bytes = await file.readAsBytes();
      formData.files.add(MapEntry(
        'files',
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: MediaType(type, subtype),
        ),
      ));
    }

    final response = await _dio.post(
      ApiConstants.uploadFiles,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );

    return _parseUploadResponse(response.data, fallbackName: fileName, fallbackMime: '$type/$subtype');
  }

  /// Upload image/video as base64 JSON payload (secure transfer over HTTPS).
  Future<FileUploadResult> uploadImageAsBase64(XFile file) async {
    final bytes = await file.readAsBytes();
    final fileName = _resolveFileName(file);
    final (type, subtype) = _mimeParts(fileName);
    final mimeType = '$type/$subtype';
    final base64String = base64Encode(bytes);
    final dataUrl = 'data:$mimeType;base64,$base64String';

    final response = await _dio.post(
      ApiConstants.uploadFiles,
      data: {
        'files': [
          {
            'base64_data': dataUrl,
            'file_name': fileName,
            'mime_type': mimeType,
          }
        ],
      },
      options: Options(contentType: 'application/json'),
    );

    return _parseUploadResponse(response.data, fallbackName: fileName, fallbackMime: mimeType);
  }

  FileUploadResult _parseUploadResponse(
    dynamic data, {
    required String fallbackName,
    required String fallbackMime,
  }) {
    if (data is Map) {
      final items = data['items'] as List?;
      if (items != null && items.isNotEmpty) {
        return FileUploadResult.fromJson(items.first as Map<String, dynamic>);
      }
      if (data['file_url'] != null) {
        return FileUploadResult.fromJson(data as Map<String, dynamic>);
      }
    }
    throw Exception('Upload response missing file data');
  }

  Future<VoiceUploadResult> uploadVoice(XFile file, {int durationMs = 0}) async {
    final formData = FormData();
    final fileName = 'voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      formData.files.add(MapEntry(
        'audio',
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: MediaType('audio', 'mp4'),
        ),
      ));
    } else {
      final bytes = await file.readAsBytes();
      formData.files.add(MapEntry(
        'audio',
        MultipartFile.fromBytes(
          bytes,
          filename: fileName,
          contentType: MediaType('audio', 'mp4'),
        ),
      ));
    }

    final response = await _dio.post(
      ApiConstants.uploadVoice,
      data: formData,
      options: Options(
        contentType: 'multipart/form-data',
        headers: {'x-duration-ms': durationMs.toString()},
      ),
    );

    final responseData = response.data as Map<String, dynamic>;
    return VoiceUploadResult(
      url: fixMediaUrl(responseData['url'] as String),
      mimeType: responseData['mime_type'] as String? ?? 'audio/mp4',
      sizeBytes: responseData['size_bytes'] as int? ?? 0,
      durationMs: responseData['duration_ms'] as int? ?? durationMs,
    );
  }
}
