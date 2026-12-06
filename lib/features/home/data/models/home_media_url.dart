import '../../../../core/api/api_keys.dart';

/// Turns a media path from the API into an absolute URL.
///
/// Returns null for a missing or blank value. Absolute `http(s)` URLs are kept
/// as they are; relative paths such as `/uploads/...` are joined onto
/// [ApiKeys.baseUrl], the same way `HomeProductModel` resolves image paths.
String? resolveHomeMediaUrl(Object? value) {
  final url = value?.toString().trim() ?? '';
  if (url.isEmpty) return null;
  if (url.startsWith('http://') || url.startsWith('https://')) return url;

  final baseUrl = ApiKeys.baseUrl.endsWith('/')
      ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
      : ApiKeys.baseUrl;
  final path = url.startsWith('/') ? url : '/$url';
  return '$baseUrl$path';
}
