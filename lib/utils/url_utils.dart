/// Utility functions for URL formatting and validation across the app.

/// Normalizes a raw user input URL into a valid web URL or scheme URL.
/// E.g.:
/// - "example.netlify.app" -> "https://example.netlify.app"
/// - "https://example.netlify.app" -> "https://example.netlify.app"
/// - "http://mysite.com" -> "http://mysite.com"
/// - "mailto:test@example.com" -> "mailto:test@example.com"
/// - "   example.com/path?q=1   " -> "https://example.com/path?q=1"
String formatWebsiteUrl(String input) {
  final trimmed = input.trim();
  if (trimmed.isEmpty) return '';

  // Check if it already contains a valid scheme (http, https, mailto, etc.)
  final Uri? parsed = Uri.tryParse(trimmed);
  if (parsed != null && parsed.hasScheme) {
    return trimmed;
  }

  // Handle case where user types "http:/" or "https:/" partially or without double slashes
  if (trimmed.toLowerCase().startsWith('http://') || trimmed.toLowerCase().startsWith('https://')) {
    return trimmed;
  }

  // Prepend https:// if no scheme is specified
  return 'https://$trimmed';
}
