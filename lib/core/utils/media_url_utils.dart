import '../constants/api_constants.dart';

/// Rewrites localhost media URLs to the configured API host so mobile can load them.
String fixMediaUrl(String url) {
  if (url.isEmpty) return url;
  if (url.contains('localhost')) {
    return url.replaceFirst(RegExp(r'http://localhost:\d+'), ApiConstants.baseUrl);
  }
  return url;
}
