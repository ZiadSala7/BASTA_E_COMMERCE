import '../../domain/entities/home_category_entity.dart';
import '../../../../core/utils/media_url.dart';

class HomeCategoryModel extends HomeCategoryEntity {
  const HomeCategoryModel({
    required super.id,
    required super.name,
    super.nameEn,
    required super.slug,
    required super.description,
    super.imageUrl,
    super.parentId,
  });

  factory HomeCategoryModel.fromJson(Map<String, dynamic> json) {
    return HomeCategoryModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? json['name_en'])?.toString(),
      slug: (json['slug'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      imageUrl:
          resolveMediaUrl(json['imageUrl']) ??
          resolveMediaUrl(json['image_url']),
      parentId: _parentId(json['parentId'] ?? json['parent_id']),
    );
  }

  static String? _parentId(Object? value) {
    final id = value?.toString().trim() ?? '';
    return id.isEmpty ? null : id;
  }
}
