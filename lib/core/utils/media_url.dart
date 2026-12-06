import '../api/api_keys.dart';

/// Turns a media path from the API into an absolute URL.
///
/// Returns null for a null or empty value. `http://` and `https://` URLs are
/// kept as they are; anything else is treated as a path on the API host and
/// joined onto [ApiKeys.baseUrl] with exactly one `/` between them, so both
/// `/uploads/a.jpg` and `uploads/a.jpg` become `<base>/uploads/a.jpg`.
///
/// Non-string values are converted with `toString()`.
///
/// By default the value is trimmed first, so a blank value returns null.
/// Pass `trim: false` to use the value exactly as received (only a truly empty
/// value returns null); some models have always resolved image paths that way.
String? resolveMediaUrl(Object? value, {bool trim = true}) {
  if (value == null) return null;
  final raw = value.toString();
  final url = trim ? raw.trim() : raw;
  if (url.isEmpty) return null;
  if (url.startsWith('http://') || url.startsWith('https://')) return url;

  final baseUrl = ApiKeys.baseUrl.endsWith('/')
      ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
      : ApiKeys.baseUrl;
  final path = url.startsWith('/') ? url : '/$url';
  return '$baseUrl$path';
}
