part of '../favorites_remote_datasource.dart';

class FavoritesRemoteDataSourceImpl implements FavoritesRemoteDataSource {
  final DioConsumer _dioConsumer;

  const FavoritesRemoteDataSourceImpl({required DioConsumer dioConsumer})
    : _dioConsumer = dioConsumer;

  @override
  Future<Set<String>> getFavoriteProductIds() async {
    final response = await _guard(() => _dioConsumer.get(Endpoints.favorites));
    return _dataList(
      response.data,
    ).map(_productIdFromFavorite).where((id) => id.isNotEmpty).toSet();
  }

  @override
  Future<List<HomeProductEntity>> getFavoriteProducts() async {
    final response = await _guard(() => _dioConsumer.get(Endpoints.favorites));
    return _dataList(
      response.data,
    ).map(_productFromFavorite).whereType<HomeProductEntity>().toList();
  }

  @override
  Future<void> toggleFavorite(String productId) async {
    await _guard(
      () => _dioConsumer.post(
        Endpoints.toggleFavorite,
        data: {'productId': productId},
      ),
    );
  }

  Future<Response> _guard(Future<Response> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw Exception(apiErrorMessage(error));
    }
  }

  List<dynamic> _dataList(dynamic data) {
    if (data is List) return data;

    if (data is Map<String, dynamic>) {
      final direct =
          data['data'] ??
          data['favorites'] ??
          data['items'] ??
          data['products'];
      if (direct is List) return direct;

      if (direct is Map<String, dynamic>) {
        final nested =
            direct['favorites'] ?? direct['items'] ?? direct['products'];
        if (nested is List) return nested;
      }
    }

    // Only convert maps that are not already Map<String, dynamic>; otherwise
    // this call would recurse forever on `{}` or `{"data": {}}`.
    if (data is Map && data is! Map<String, dynamic>) {
      return _dataList(Map<String, dynamic>.from(data));
    }

    return const <dynamic>[];
  }

  String _productIdFromFavorite(dynamic item) {
    if (item is String) return item;
    if (item is! Map) return '';

    final favorite = Map<String, dynamic>.from(item);
    final rawProduct = favorite['product'];
    final product = rawProduct is Map
        ? Map<String, dynamic>.from(rawProduct)
        : null;

    return (favorite['productId'] ??
            favorite['product_id'] ??
            (rawProduct is Map ? null : rawProduct) ??
            product?['id'] ??
            product?['_id'] ??
            favorite['id'] ??
            favorite['_id'] ??
            '')
        .toString();
  }

  HomeProductEntity? _productFromFavorite(dynamic item) {
    if (item is! Map) return null;

    final favorite = Map<String, dynamic>.from(item);
    final rawProduct = favorite['product'] ?? favorite['productData'];
    if (rawProduct is Map) {
      return HomeProductModel.fromJson(Map<String, dynamic>.from(rawProduct));
    }

    final id = _productIdFromFavorite(favorite);
    if (id.isEmpty) return null;

    final productLike = Map<String, dynamic>.from(favorite);
    productLike['id'] = id;
    return HomeProductModel.fromJson(productLike);
  }
}
