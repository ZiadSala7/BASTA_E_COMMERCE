import 'package:busta/core/api/api_keys.dart';
import 'package:busta/core/utils/media_url.dart';
import 'package:flutter_test/flutter_test.dart';

/// [ApiKeys.baseUrl] without its trailing slash.
final String _base = ApiKeys.baseUrl.endsWith('/')
    ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
    : ApiKeys.baseUrl;

void main() {
  group('resolveMediaUrl', () {
    test('returns null for a missing or empty value', () {
      expect(resolveMediaUrl(null), isNull);
      expect(resolveMediaUrl(''), isNull);
      expect(resolveMediaUrl(null, trim: false), isNull);
      expect(resolveMediaUrl('', trim: false), isNull);
    });

    test('returns null for a blank value (trimmed by default)', () {
      expect(resolveMediaUrl('   '), isNull);
      expect(resolveMediaUrl('\n\t'), isNull);
    });

    test('keeps absolute http and https URLs as they are', () {
      expect(
        resolveMediaUrl('https://cdn.example.com/a.png'),
        'https://cdn.example.com/a.png',
      );
      expect(
        resolveMediaUrl('http://cdn.example.com/a.png'),
        'http://cdn.example.com/a.png',
      );
    });

    test('joins a path with a leading slash onto the base URL', () {
      expect(
        resolveMediaUrl('/uploads/products/a.png'),
        '$_base/uploads/products/a.png',
      );
    });

    test('adds the missing slash for a path without one', () {
      expect(
        resolveMediaUrl('uploads/products/a.png'),
        '$_base/uploads/products/a.png',
      );
    });

    test('never produces a double slash between base and path', () {
      final url = resolveMediaUrl('/uploads/a.png')!;
      expect(url.substring('https://'.length), isNot(contains('//')));
    });

    test('trims surrounding whitespace by default', () {
      expect(resolveMediaUrl('  /uploads/a.png \n'), '$_base/uploads/a.png');
      expect(
        resolveMediaUrl(' https://cdn.example.com/a.png '),
        'https://cdn.example.com/a.png',
      );
    });

    test('trim: false uses the value exactly as received', () {
      expect(
        resolveMediaUrl('/uploads/a.png', trim: false),
        '$_base/uploads/a.png',
      );
      expect(
        resolveMediaUrl('uploads/a.png', trim: false),
        '$_base/uploads/a.png',
      );
      expect(
        resolveMediaUrl('https://cdn.example.com/a.png', trim: false),
        'https://cdn.example.com/a.png',
      );
      expect(
        resolveMediaUrl(' /uploads/a.png', trim: false),
        '$_base/ /uploads/a.png',
      );
      expect(resolveMediaUrl('   ', trim: false), '$_base/   ');
    });

    test('converts non-string values with toString()', () {
      expect(resolveMediaUrl(42), '$_base/42');
    });

    test('treats a protocol-relative //host URL as a path on the API host', () {
      expect(
        resolveMediaUrl('//cdn.example.com/a.png'),
        '$_base//cdn.example.com/a.png',
      );
    });

    test('only recognises lower-case http(s) schemes', () {
      expect(
        resolveMediaUrl('HTTPS://cdn.example.com/a.png'),
        '$_base/HTTPS://cdn.example.com/a.png',
      );
    });
  });
}
