import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:wechat_assets_picker/wechat_assets_picker.dart';

/// Opens the phone photo gallery (not the file manager) for images and videos.
class GalleryPickerService {
  /// Uses PhotoManager as the single source of truth (works with partial access).
  static Future<bool> _requestGalleryAccess() async {
    if (kIsWeb) return true;

    final state = await PhotoManager.requestPermissionExtend(
      requestOption: const PermissionRequestOption(
        androidPermission: AndroidPermission(
          type: RequestType.common,
          mediaLocation: false,
        ),
      ),
    );

    return state.isAuth ||
        state == PermissionState.limited ||
        state == PermissionState.authorized;
  }

  /// Show the in-app gallery picker (photo grid, not file manager).
  static Future<XFile?> pickWithContext(
    BuildContext context, {
    RequestType requestType = RequestType.common,
  }) async {
    final hasAccess = await _requestGalleryAccess();
    if (!hasAccess) {
      throw Exception(
        'Photo library access is required. Open Settings and allow Photos access for Chat CRM.',
      );
    }

    if (!context.mounted) return null;

    if (kIsWeb) {
      return _pickWithImagePicker(requestType);
    }

    try {
      final entities = await AssetPicker.pickAssets(
        context,
        pickerConfig: AssetPickerConfig(
          maxAssets: 1,
          requestType: requestType,
          pickerTheme: AssetPicker.themeData(
            const Color(0xFF1F2C34),
            light: false,
          ),
          textDelegate: const EnglishAssetPickerTextDelegate(),
        ),
      );

      if (entities != null && entities.isNotEmpty) {
        final entity = entities.first;
        final file = await entity.file;
        if (file != null) {
          final mime = await entity.mimeTypeAsync;
          return XFile(file.path, mimeType: mime);
        }
        final bytes = await entity.originBytes;
        if (bytes != null) {
          final ext = entity.mimeType?.split('/').last ?? 'jpg';
          return XFile.fromData(bytes, mimeType: entity.mimeType, name: 'gallery_$ext');
        }
      }
    } catch (_) {
      // Asset picker failed — fall through to native gallery intent.
    }

    return _pickWithImagePicker(requestType);
  }

  static Future<XFile?> _pickWithImagePicker(RequestType requestType) async {
    final picker = ImagePicker();
    if (requestType == RequestType.video) {
      return picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );
    }
    if (requestType == RequestType.image) {
      return picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
    }
    // common: try image first (native gallery), then video.
    final image = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (image != null) return image;
    return picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 5),
    );
  }
}
