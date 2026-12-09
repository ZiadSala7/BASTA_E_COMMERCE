import '../../../../core/utils/media_url.dart';
import '../../domain/entities/home_banner_entity.dart';

class HomeBannerModel extends HomeBannerEntity {
  const HomeBannerModel({
    required super.id,
    required super.title,
    required super.imageUrl,
    super.targetUrl,
    super.buttonText = '',
  });

  factory HomeBannerModel.fromJson(Map<String, dynamic> json) {
    return HomeBannerModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? '').toString(),
      imageUrl:
          resolveMediaUrl(json['imageUrl'] ?? json['image_url'], trim: false) ??
          '',
      // The API sends `linkUrl`; the other keys are kept for older payloads.
      targetUrl: _nonEmpty(
        json['linkUrl'] ??
            json['link_url'] ??
            json['targetUrl'] ??
            json['target_url'],
      ),
      // Empty = the card shows "Shop now" in the app language (APP-20).
      buttonText: (json['buttonText'] ?? json['button_text'] ?? '').toString(),
    );
  }

  static String? _nonEmpty(Object? value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? null : text;
  }
}
