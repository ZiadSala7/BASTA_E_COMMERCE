import '../../../../core/api/api_keys.dart';
import '../../domain/entities/home_banner_entity.dart';

class HomeBannerModel extends HomeBannerEntity {
  const HomeBannerModel({
    required super.id,
    required super.title,
    required super.imageUrl,
    super.targetUrl,
    super.buttonText = 'تسوق الآن',
  });

  factory HomeBannerModel.fromJson(Map<String, dynamic> json) {
    return HomeBannerModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      imageUrl: _absoluteUrl(
        (json['imageUrl'] ?? json['image_url'] ?? '').toString(),
      ),
      // The API sends `linkUrl`; the other keys are kept for older payloads.
      targetUrl: _nonEmpty(
        json['linkUrl'] ??
            json['link_url'] ??
            json['targetUrl'] ??
            json['target_url'],
      ),
      buttonText: (json['buttonText'] ?? json['button_text'] ?? 'تسوق الآن')
          .toString(),
    );
  }

  static String? _nonEmpty(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }

  static String _absoluteUrl(String url) {
    if (url.isEmpty ||
        url.startsWith('http://') ||
        url.startsWith('https://')) {
      return url;
    }

    final baseUrl = ApiKeys.baseUrl.endsWith('/')
        ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
        : ApiKeys.baseUrl;
    final path = url.startsWith('/') ? url : '/$url';
    return '$baseUrl$path';
  }
}
