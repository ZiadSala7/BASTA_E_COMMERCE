part of '../products_listing_page.dart';

class _ProductsListingPageState extends State<ProductsListingPage> {
  static const int _pageLimit = 10;
  static const Duration _searchDebounce = Duration(milliseconds: 400);

  /// Load the next page when less than this much is left below the view.
  static const double _loadMoreThreshold = 320;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final GetHomeProductsUseCase _getProducts;
  late final AddCartItemUseCase _addCartItem;
  late final FavoritesController _favoritesController;

  final List<HomeProductEntity> _products = [];

  /// CAT1, as on the website's category page: a main category's
  /// subcategories, or a subcategory's sisters. Empty without a category.
  List<HomeCategoryEntity> _subCategories = const [];

  /// On a store's page: the main categories its products are in, to filter
  /// the store's products by. Empty elsewhere.
  List<HomeCategoryEntity> _storeCategories = const [];

  /// The store category chosen on a store's page; null shows them all.
  String? _storeCategorySlug;
  final Set<String> _addingProductIds = <String>{};
  String _searchQuery = '';
  String _sortBy = 'newest';
  double _minPrice = 0;
  double _maxPrice = PriceFilterRange.noLimit;
  bool _showOnlySales = false;
  bool _isLoadingInitial = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  int _page = 1;
  Timer? _searchDebounceTimer;

  /// Bumped on every first-page load so answers to older requests (a
  /// previous search, or a "load more" still in flight) are dropped.
  int _loadGeneration = 0;

  String? get _categorySlug => widget.args?.categorySlug;
  String? get _storeSlug => widget.args?.storeSlug ?? widget.storeId;

  /// A store's page (not a category page narrowed to one store).
  bool get _isStorePage =>
      (_storeSlug?.isNotEmpty ?? false) && (_categorySlug?.isEmpty ?? true);
  String _screenTitle(AppLocalizations l10n) =>
      widget.args?.title ??
      widget.category ??
      l10n.pick(ar: 'كل المنتجات', en: 'All Products');

  @override
  void initState() {
    super.initState();
    _getProducts = sl<GetHomeProductsUseCase>();
    _addCartItem = sl<AddCartItemUseCase>();
    _favoritesController = sl<FavoritesController>();
    _favoritesController.refresh();
    _scrollController.addListener(_onScroll);
    // Opened from a website link: /sales (discounted only) or /search?q=...
    _showOnlySales = widget.args?.onSale ?? false;
    final initialSearch = widget.args?.search?.trim() ?? '';
    if (initialSearch.isNotEmpty) {
      _searchQuery = initialSearch;
      _searchController.text = initialSearch;
    }
    _loadFirstPage();
    _loadSubCategories();
    _loadStoreCategories();
  }

  /// Like the subcategories row, a shortcut: without an answer the store's
  /// page shows no categories. One category alone is nothing to choose from.
  Future<void> _loadStoreCategories() async {
    if (!_isStorePage) return;
    try {
      final categories = await sl<GetHomeCategoriesUseCase>().forStore(
        _storeSlug!,
      );
      if (!mounted || categories.length < 2) return;
      setState(() => _storeCategories = categories);
    } catch (_) {}
  }

  void _selectStoreCategory(HomeCategoryEntity category) {
    final slug = category.slug.isEmpty ? null : category.slug;
    if (slug == _storeCategorySlug) return;
    setState(() => _storeCategorySlug = slug);
    _loadFirstPage();
  }

  /// "All" first, then the store's categories.
  List<HomeCategoryEntity> _storeCategoryChips(AppLocalizations l10n) => [
    HomeCategoryEntity(
      id: '',
      name: l10n.pick(ar: 'الكل', en: 'All'),
      slug: '',
      description: '',
    ),
    ..._storeCategories,
  ];

  /// The row is a shortcut: if the categories cannot be loaded, the page
  /// simply shows none.
  Future<void> _loadSubCategories() async {
    final slug = _categorySlug;
    if (slug == null || slug.isEmpty) return;
    try {
      final all = await sl<GetHomeCategoriesUseCase>()();
      if (!mounted) return;
      setState(() => _subCategories = subCategoriesAround(all, slug));
    } catch (_) {}
  }

  void _openSubCategory(HomeCategoryEntity category) {
    if (category.slug == _categorySlug) return;
    final args = ProductsListingArgs(
      categorySlug: category.slug,
      title: category.localizedName(
        Localizations.localeOf(context).languageCode,
      ),
    );
    // From a main category: a new page, so "back" returns to it. Between
    // sister subcategories: replace, so "back" does not walk through each.
    final onSubCategory = _subCategories.any((c) => c.slug == _categorySlug);
    if (onSubCategory) {
      context.pushReplacement(AppRoutes.products, extra: args);
    } else {
      context.push(AppRoutes.products, extra: args);
    }
  }

  @override
  void dispose() {
    _searchDebounceTimer?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  Future<void> _loadFirstPage() async {
    final generation = ++_loadGeneration;
    setState(() {
      _page = 1;
      _products.clear();
      _hasMore = true;
      _errorMessage = null;
      _isLoadingInitial = true;
      _isLoadingMore = false;
    });

    try {
      final products = await _fetchPage(1);
      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        // The backend ignores `limit`, so a page's size says nothing about
        // whether more exist: keep going until a page brings nothing new.
        _hasMore = _addNewProducts(products) > 0;
        _isLoadingInitial = false;
      });
      _fillViewportAfterFrame();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        _errorMessage = _cleanError(error);
        _isLoadingInitial = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoadingInitial || _isLoadingMore || !_hasMore) return;

    setState(() {
      _isLoadingMore = true;
      _errorMessage = null;
    });

    final generation = _loadGeneration;
    try {
      final nextPage = _page + 1;
      final products = await _fetchPage(nextPage);
      if (!mounted || generation != _loadGeneration) return;

      setState(() {
        _page = nextPage;
        _hasMore = _addNewProducts(products) > 0;
        _isLoadingMore = false;
      });
      _fillViewportAfterFrame();
    } catch (error) {
      if (!mounted || generation != _loadGeneration) return;

      final message = _cleanError(error);
      setState(() {
        _errorMessage = message;
        _isLoadingMore = false;
      });
      _showNextPageError(message);
    }
  }

  /// The grid only asks for more on scroll, so when the loaded (and locally
  /// filtered) products don't fill the screen nothing would ever load the
  /// next page. After the frame is laid out, load it if there is no room
  /// left to scroll. Each load ends by calling this again, which stops on
  /// the last page, while a load is running, or after an error.
  void _fillViewportAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isLoadingInitial || _isLoadingMore || !_hasMore) return;
      if (_errorMessage != null) return;

      // No grid on screen (every loaded product is filtered out) counts as
      // an unfilled screen.
      if (_scrollController.hasClients) {
        final position = _scrollController.position;
        if (!position.hasContentDimensions) return;
        if (position.extentAfter >= _loadMoreThreshold) return;
      }
      _loadNextPage();
    });
  }

  void _showNextPageError(String message) {
    if (_products.isEmpty) return; // The empty state shows it with a retry.

    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: l10n.pick(ar: 'حاول مرة أخرى', en: 'Try Again'),
            onPressed: _loadNextPage,
          ),
        ),
      );
  }

  Future<List<HomeProductEntity>> _fetchPage(int page) {
    return _getProducts(
      categorySlug: _categorySlug ?? _storeCategorySlug,
      storeSlug: _storeSlug,
      search: _searchQuery,
      onSale: widget.args?.onSale ?? false,
      page: page,
      limit: _pageLimit,
    );
  }

  /// Appends the products not already listed (by id) and returns how many
  /// were new.
  int _addNewProducts(List<HomeProductEntity> products) {
    final knownIds = _products.map((product) => product.id).toSet();
    var added = 0;
    for (final product in products) {
      if (knownIds.add(product.id)) {
        _products.add(product);
        added++;
      }
    }
    return added;
  }

  void _onSearchChanged(String value) {
    _searchDebounceTimer?.cancel();
    _searchDebounceTimer = Timer(_searchDebounce, () {
      final query = value.trim();
      if (!mounted || query == _searchQuery) return;
      _searchQuery = query;
      _loadFirstPage();
    });
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.extentAfter < _loadMoreThreshold) {
      _loadNextPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      body: Column(
        children: [
          CustomAppBar(
            title: _screenTitle(l10n),
            leading: IconButton(
              onPressed: () => AppNavigation.popOrGo(context),
              tooltip: l10n.back,
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            ),
            showSearch: true,
            searchController: _searchController,
            searchHint: l10n.pick(
              ar: 'ابحث عن المنتجات...',
              en: 'Search products...',
            ),
            onSearchChanged: _onSearchChanged,
            actions: [
              IconButton(
                onPressed: _showFilterBottomSheet,
                icon: const Icon(Icons.filter_list),
              ),
            ],
          ),
          _ActiveFiltersBar(
            sortBy: _sortBy,
            onSortChanged: (value) => setState(() => _sortBy = value),
            onClearFilters: _clearFilters,
          ),
          if (_subCategories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: SubCategoriesRow(
                items: _subCategories,
                selectedSlug: _categorySlug,
                onTap: _openSubCategory,
              ),
            ),
          if (_storeCategories.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: SubCategoriesRow(
                key: const ValueKey('store-categories-row'),
                items: _storeCategoryChips(l10n),
                selectedSlug: _storeCategorySlug ?? '',
                onTap: _selectStoreCategory,
              ),
            ),
          Expanded(child: _buildProductsGrid()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showFilterBottomSheet,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        child: const Icon(Icons.filter_list),
      ),
    );
  }

  Widget _buildProductsGrid() {
    final l10n = AppLocalizations.of(context)!;

    if (_isLoadingInitial) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_products.isEmpty && _errorMessage != null) {
      return EmptyState(
        icon: Icons.wifi_off_rounded,
        title: l10n.pick(
          ar: 'تعذر تحميل المنتجات',
          en: 'Could not load products',
        ),
        message: _errorMessage,
        actionLabel: l10n.pick(ar: 'حاول مرة أخرى', en: 'Try Again'),
        onActionTap: _loadFirstPage,
      );
    }

    final filteredProducts = _filteredProducts();

    if (filteredProducts.isEmpty) {
      // Later pages may still hold matches for the local filters.
      if (_isLoadingMore) {
        return const Center(child: CircularProgressIndicator());
      }
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: l10n.pick(ar: 'لا توجد منتجات', en: 'No products found'),
        message: l10n.pick(
          ar: 'جرّب بحثًا مختلفًا أو نطاق سعر أو فلتر عروض آخر.',
          en: 'Try a different search, price range, or sale filter.',
        ),
        actionLabel: l10n.pick(ar: 'مسح الفلاتر', en: 'Clear Filters'),
        onActionTap: _clearFilters,
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        await Future.wait([_loadFirstPage(), _favoritesController.refresh()]);
      },
      child: AnimatedBuilder(
        animation: _favoritesController,
        builder: (context, child) {
          return GridView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.58,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemCount: filteredProducts.length + (_isLoadingMore ? 2 : 0),
            itemBuilder: (context, index) {
              if (index >= filteredProducts.length) {
                return const Center(child: CircularProgressIndicator());
              }

              final product = filteredProducts[index];
              return ProductCard(
                id: product.id,
                title: product.name,
                price: product.hasPriceRange
                    ? l10n.pick(
                        ar: 'من ${_formatPrice(product.price, l10n)}',
                        en: 'From ${_formatPrice(product.price, l10n)}',
                      )
                    : _formatPrice(product.price, l10n),
                oldPrice: product.compareAtPrice == null
                    ? null
                    : _formatPrice(product.compareAtPrice, l10n),
                storeName: product.storeName,
                imageUrl: product.imageUrl,
                discountBadge: _discountLabel(product),
                isFavorite: _favoritesController.isFavorite(product.id),
                isFavoriteUpdating: _favoritesController.isUpdating(product.id),
                isAddingToCart: _addingProductIds.contains(product.id),
                onTap: () {
                  final detail = _detailArgs(product);
                  context.push(AppRoutes.productDetail, extra: detail);
                },
                onFavoriteTap: () => _toggleFavorite(product),
                onAddToCart: () => _addProductToCart(product),
              );
            },
          );
        },
      ),
    );
  }

  List<HomeProductEntity> _filteredProducts() {
    // Search is done by the server; price and sale filters stay local.
    final products = _products.where((product) {
      if (_showOnlySales && !product.hasDiscount) return false;

      final price = product.price ?? 0;
      if (price < _minPrice || price > _maxPrice) return false;

      return true;
    }).toList();

    // Ties keep the server's order (List.sort is not stable).
    final serverOrder = {
      for (var i = 0; i < _products.length; i++) _products[i].id: i,
    };
    products.sort((a, b) {
      final byRule = _sortProducts(a, b);
      if (byRule != 0) return byRule;
      return serverOrder[a.id]!.compareTo(serverOrder[b.id]!);
    });
    return products;
  }

  int _sortProducts(HomeProductEntity a, HomeProductEntity b) {
    switch (_sortBy) {
      case 'price_low':
        return (a.price ?? 0).compareTo(b.price ?? 0);
      case 'price_high':
        return (b.price ?? 0).compareTo(a.price ?? 0);
      case 'sale':
        final aDiscount = (a.compareAtPrice ?? a.price ?? 0) - (a.price ?? 0);
        final bDiscount = (b.compareAtPrice ?? b.price ?? 0) - (b.price ?? 0);
        return bDiscount.compareTo(aDiscount);
      case 'newest':
      default:
        return _compareNewestFirst(a.createdAt, b.createdAt);
    }
  }

  /// Newest first; products without a date go last.
  static int _compareNewestFirst(DateTime? a, DateTime? b) {
    if (a == null && b == null) return 0;
    if (a == null) return 1;
    if (b == null) return -1;
    return b.compareTo(a);
  }

  ProductDetailArgs _detailArgs(HomeProductEntity product) {
    final l10n = AppLocalizations.of(context)!;

    return ProductDetailArgs(
      id: product.id,
      slug: product.slug,
      title: product.name,
      price: _formatPrice(product.price, l10n),
      unitPrice: product.price ?? 0.0,
      oldPrice: product.compareAtPrice == null
          ? null
          : _formatPrice(product.compareAtPrice, l10n),
      compareAtPrice: product.compareAtPrice,
      imageUrl: product.imageUrl,
      storeName: product.storeName,
      storeSlug: product.storeSlug,
      discountBadge: _discountLabel(product),
    );
  }

  String _formatPrice(double? value, AppLocalizations l10n) {
    if (value == null) return '';
    return l10n.formatPrice(value);
  }

  String? _discountLabel(HomeProductEntity product) {
    if (!product.hasDiscount) return null;

    final discount =
        ((product.compareAtPrice! - product.price!) /
                product.compareAtPrice! *
                100)
            .round();
    return '$discount%';
  }

  /// Data sources already throw `Exception(apiErrorMessage(...))`, so only
  /// the "Exception: " prefix is dropped. Anything else (a raw Dio error, a
  /// parse or type error) never reaches the screen as text.
  String _cleanError(Object error) {
    if (error is DioException) return apiErrorMessage(error);

    final text = error.toString();
    const prefix = 'Exception: ';
    if (error is Exception && text.startsWith(prefix)) {
      final message = text.substring(prefix.length).trim();
      if (message.isNotEmpty) return message;
    }
    return AppLocalizations.of(context)!.pick(
      ar: 'حدث خطأ غير متوقع. حاول مرة أخرى.',
      en: 'Something went wrong. Please try again.',
    );
  }

  Future<void> _addProductToCart(HomeProductEntity product) async {
    if (_addingProductIds.contains(product.id)) return;

    // Several sizes/options: the customer chooses on the product page
    // instead of the server silently picking one (APP-6).
    if (product.needsVariantChoice) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.chooseOptionsTitle),
          ),
        );
      context.push(AppRoutes.productDetail, extra: _detailArgs(product));
      return;
    }

    setState(() => _addingProductIds.add(product.id));
    try {
      await _addCartItem(productId: product.id, quantity: 1);
      if (!mounted) return;

      final l10n = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.pick(
                ar: 'تمت إضافة ${product.name} إلى السلة',
                en: '${product.name} added to cart',
              ),
            ),
          ),
        );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_cleanError(error))));
    } finally {
      if (mounted) {
        setState(() => _addingProductIds.remove(product.id));
      }
    }
  }

  Future<void> _toggleFavorite(HomeProductEntity product) async {
    try {
      await _favoritesController.toggle(product.id);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_cleanError(error))));
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => _FilterBottomSheet(
        currentMinPrice: _minPrice,
        currentMaxPrice: _maxPrice,
        priceCeiling: PriceFilterRange.ceilingFor(
          _products.map((product) => product.price),
        ),
        currentSortBy: _sortBy,
        showOnlySales: _showOnlySales,
        onApplyFilters: (minPrice, maxPrice, sortBy, showOnlySales) {
          setState(() {
            _minPrice = minPrice;
            _maxPrice = maxPrice;
            _sortBy = sortBy;
            _showOnlySales = showOnlySales;
          });
          _fillViewportAfterFrame();
          Navigator.pop(context);
        },
      ),
    );
  }

  void _clearFilters() {
    _searchDebounceTimer?.cancel();
    final hadServerFilter =
        _searchQuery.isNotEmpty || _storeCategorySlug != null;
    setState(() {
      _storeCategorySlug = null;
      _searchQuery = '';
      _searchController.clear();
      _sortBy = 'newest';
      _minPrice = 0;
      _maxPrice = PriceFilterRange.noLimit;
      _showOnlySales = false;
    });
    if (hadServerFilter) {
      _loadFirstPage();
    } else {
      _fillViewportAfterFrame();
    }
  }
}
