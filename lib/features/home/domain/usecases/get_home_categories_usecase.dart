import '../entities/home_category_entity.dart';
import '../repositories/home_catalog_repository.dart';

class GetHomeCategoriesUseCase {
  final HomeCatalogRepository _repository;

  const GetHomeCategoriesUseCase(this._repository);

  Future<List<HomeCategoryEntity>> call() {
    return _repository.getCategories();
  }

  /// The main categories a store's products can be filtered by.
  Future<List<HomeCategoryEntity>> forStore(String storeSlug) {
    return _repository.getStoreCategories(storeSlug);
  }
}
