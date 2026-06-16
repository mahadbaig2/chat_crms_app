/// Shared chat UX constants aligned with web + user requirements.
class ChatConstants {
  ChatConstants._();

  /// Delete-for-everyone window (5 minutes), matching product requirement.
  static const int deleteForEveryoneWindowSeconds = 5 * 60;

  /// Minimum characters before triggering server-side search.
  static const int searchMinQueryLength = 2;

  /// Debounce delay for search inputs.
  static const Duration searchDebounce = Duration(milliseconds: 250);
}
