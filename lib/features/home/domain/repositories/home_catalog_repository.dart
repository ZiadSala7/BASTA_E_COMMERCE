import '../entities/home_banner_entity.dart';
import '../entities/home_category_entity.dart';
import '../entities/home_product_entity.dart';
import '../entities/home_store_entity.dart';
import '../entities/paginated_home_stores_entity.dart';

abstract class HomeCatalogRepository {
  Future<List<HomeBannerEntity>> getBanners();

  Future<List<HomeCategoryEntity>> getCategories();

  /// The main categories holding at least one of this store's products.
  Future<List<HomeCategoryEntity>> getStoreCategories(String storeSlug);

  Future<List<HomeProductEntity>> getProducts({
    String? categorySlug,
    String? storeSlug,
    String? search,
    bool onSale = false,
    int page = 1,
    int limit = 10,
  });

  Future<PaginatedHomeStoresEntity> getStores({int page = 1, int limit = 10});

  Future<HomeStoreEntity?> getStoreBySlug(String slug);
}
