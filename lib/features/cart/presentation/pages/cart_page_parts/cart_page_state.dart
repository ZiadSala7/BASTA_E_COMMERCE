part of '../cart_page.dart';

class _CartPageState extends State<CartPage> {
  static const LatLng _defaultDeliveryLocation = LatLng(31.9539, 35.9106);

  final TextEditingController _couponController = TextEditingController();
  late final CartRepository _cartRepository;
  late final CartBadgeController _cartBadgeController;
  late final FavoritesController _favoritesController;
  late final CalculateShippingUseCase _calculateShipping;

  final List<_CartProduct> _items = <_CartProduct>[];
  final Set<String> _updatingItemIds = <String>{};
  bool _isLoading = true;
  bool _isApplyingCoupon = false;
  double _liveShippingFee = 0.0;

  /// Coupon saved on the cart, as `GET /carts` reports it: the server keeps
  /// it after apply-coupon and checks it again whenever the items change.
  String? _serverCouponCode;
  double _serverCouponDiscount = 0;

  /// Why the saved coupon stopped applying (from `couponError`), if it did.
  String? _couponNotice;
  String? _errorMessage;
  String? _lastShippingRequestKey;

  @override
  void initState() {
    super.initState();
    _cartRepository = sl<CartRepository>();
    _cartBadgeController = sl<CartBadgeController>();
    _favoritesController = sl<FavoritesController>();
    _calculateShipping = sl<CalculateShippingUseCase>();
    _favoritesController.addListener(_onFavoritesChanged);
    _favoritesController.refresh();
    _cartBadgeController.addListener(_onCartBadgeChanged);
    _loadCart();
  }

  @override
  void dispose() {
    _couponController.dispose();
    _favoritesController.removeListener(_onFavoritesChanged);
    _cartBadgeController.removeListener(_onCartBadgeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final localizedItems = _items
        .map(
          (item) => item.copyWith(
            isFavorite: _favoritesController.isFavorite(
              item.productId.isNotEmpty ? item.productId : item.id,
            ),
          ),
        )
        .toList(growable: false);
    final cartGroups = _cartGroups(localizedItems);
    final itemCount = localizedItems.fold<int>(
      0,
      (total, item) => total + item.quantity,
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          _CartHeader(itemCount: itemCount, subtotal: _subtotal),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _loadCart,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.4,
                          child: EmptyState(
                            icon: Icons.error_outline_rounded,
                            title: l10n.pick(
                              ar: 'تعذر تحميل السلة',
                              en: 'Could not load cart',
                            ),
                            message: _errorMessage,
                            actionLabel: l10n.pick(
                              ar: 'إعادة المحاولة',
                              en: 'Retry',
                            ),
                            onActionTap: _loadCart,
                          ),
                        ),
                      ],
                    )
                  : localizedItems.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        SizedBox(
                          height: MediaQuery.of(context).size.height * 0.4,
                          child: EmptyState(
                            icon: Icons.shopping_cart_outlined,
                            title: l10n.cart,
                            message: l10n.pick(
                              ar: 'سلة التسوق فارغة الآن. ابدأ بإضافة منتجاتك المفضلة.',
                              en: 'Your cart is empty right now. Start adding products you love.',
                            ),
                            actionLabel: l10n.shopNow,
                            onActionTap: widget.onStartShopping,
                          ),
                        ),
                      ],
                    )
                  : ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                      children: [
                        _OrderReadinessPanel(
                          itemCount: itemCount,
                          subtotal: _subtotal,
                        ),
                        const SizedBox(height: 16),
                        _SectionTitle(
                          title: l10n.pick(
                            ar: 'منتجات السلة',
                            en: 'Cart items',
                          ),
                          subtitle: l10n.pick(
                            ar: localizedItems.length == 1
                                ? 'منتج واحد جاهز للطلب'
                                : '${localizedItems.length} منتجات جاهزة للطلب',
                            en: localizedItems.length == 1
                                ? '1 product ready for checkout'
                                : '${localizedItems.length} products ready for checkout',
                          ),
                        ),
                        const SizedBox(height: 12),
                        for (
                          var groupIndex = 0;
                          groupIndex < cartGroups.length;
                          groupIndex++
                        ) ...[
                          _VendorCartSection(
                            group: cartGroups[groupIndex],
                            updatingItemIds: _updatingItemIds,
                            onIncrement: (index) => _changeQuantity(index, 1),
                            onDecrement: (index) => _changeQuantity(index, -1),
                            onRemove: _removeItem,
                            onFavoriteTap: _toggleFavorite,
                          ),
                          if (groupIndex != cartGroups.length - 1)
                            const SizedBox(height: 14),
                        ],
                        const SizedBox(height: 18),
                        _BackendCouponCard(
                          controller: _couponController,
                          hasDiscount:
                              _activeCouponCode != null || _discount > 0,
                          appliedCode: _activeCouponCode,
                          isLoading: _isApplyingCoupon,
                          onApply: _applyCoupon,
                          onRemove: _removeCoupon,
                          notice: _couponNotice,
                        ),
                        const SizedBox(height: 12),
                        _DeliveryNote(
                          message: l10n.deliveryNote,
                          estimatedDate: l10n.pick(
                            ar: 'التوصيل المتوقع خلال 2-4 أيام',
                            en: 'Estimated delivery in 2-4 days',
                          ),
                        ),
                        const SizedBox(height: 144),
                      ],
                    ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          _isLoading || _errorMessage != null || localizedItems.isEmpty
          ? null
          : _CartCheckoutSummary(
              subtotal: _subtotal,
              shipping: _shipping,
              discount: _discount,
              couponCode: _activeCouponCode,
              onCheckout: _openCheckout,
            ),
    );
  }

  double get _subtotal {
    return _items.fold<double>(
      0,
      (total, item) => total + (item.unitPrice * item.quantity),
    );
  }

  double get _shipping => _items.isEmpty ? 0 : _liveShippingFee;

  /// The coupon in effect on the cart.
  String? get _activeCouponCode {
    final trimmed = _serverCouponCode?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  double get _discount => _activeCouponCode == null ? 0 : _serverCouponDiscount;

  /// Replaces the shown items and server coupon with [cart]. Call inside
  /// `setState`.
  void _applyCartSnapshot(CartDataEntity cart) {
    _items
      ..clear()
      ..addAll(
        cart.items.map((item) => _CartProduct.fromEntity(item, context)),
      );
    _serverCouponCode = cart.appliedCouponCode;
    _serverCouponDiscount = cart.appliedCouponCode == null
        ? 0
        : cart.couponDiscount;
    final couponError = cart.couponError;
    _couponNotice = couponError == null
        ? null
        : localizedServerMessage(couponError);
  }

  Future<void> _updateShippingFee() async {
    if (_items.isEmpty) {
      if (mounted && _liveShippingFee != 0) {
        setState(() => _liveShippingFee = 0);
      }
      return;
    }

    final addresses = SavedAddressesLocalDataSource.load();
    final defaultAddress = addresses.cast<SavedAddressModel?>().firstWhere(
      (a) => a?.isDefault == true,
      orElse: () => addresses.isNotEmpty ? addresses.first : null,
    );
    var city = (defaultAddress != null && defaultAddress.city.isNotEmpty)
        ? defaultAddress.city
        : '';
    String? street = defaultAddress?.street;

    if (city.isEmpty) {
      try {
        final placemarks = await placemarkFromCoordinates(
          _defaultDeliveryLocation.latitude,
          _defaultDeliveryLocation.longitude,
        );
        if (placemarks.isNotEmpty) {
          final placemark = placemarks.first;
          city =
              placemark.locality ??
              placemark.subAdministrativeArea ??
              placemark.administrativeArea ??
              '';
          street ??= placemark.street;
        }
      } catch (_) {}
    }

    if (city.isEmpty) city = 'Amman';

    final requestKey = '${city.trim().toLowerCase()}|${street?.trim() ?? ''}';
    if (_lastShippingRequestKey == requestKey) return;
    _lastShippingRequestKey = requestKey;

    try {
      final rate = await _calculateShipping(city: city, streetAddress: street);
      if (!mounted) return;
      setState(() {
        _liveShippingFee = rate.shippingFee;
      });
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(_cleanError(error));
    }
  }

  List<_VendorCartGroup> _cartGroups(List<_CartProduct> items) {
    final groupsByKey = <String, _VendorCartGroup>{};

    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      groupsByKey
          .putIfAbsent(
            item.storeGroupKey,
            () => _VendorCartGroup(
              storeId: item.storeId,
              storeName: item.storeName,
              storeSlug: item.storeSlug,
              items: <_IndexedCartProduct>[],
            ),
          )
          .items
          .add(_IndexedCartProduct(index: index, item: item));
    }

    return groupsByKey.values.toList(growable: false);
  }

  Future<void> _loadCart() async {
    _lastShippingRequestKey = null;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final cart = await _cartRepository.getCart();
      if (!mounted) return;
      _cartBadgeController.setItems(cart.items);
      setState(() {
        _applyCartSnapshot(cart);
        _isLoading = false;
      });
      _updateShippingFee();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _errorMessage = _cleanError(error);
        _isLoading = false;
      });
    }
  }

  Future<void> _changeQuantity(int index, int change) async {
    if (index < 0 || index >= _items.length) return;
    final item = _items[index];
    if (_updatingItemIds.contains(item.id)) return;

    final previousQuantity = item.quantity;
    final quantity = previousQuantity + change;

    if (quantity < 1) {
      await _removeItem(index);
      return;
    }

    if (item.stockQuantity > 0 && quantity > item.stockQuantity) {
      final l10n = AppLocalizations.of(context)!;
      _showSnackBar(
        l10n.pick(
          ar: 'الكمية المتوفرة في المخزون هي ${item.stockQuantity} فقط',
          en: 'Only ${item.stockQuantity} items left in stock',
        ),
      );
      return;
    }

    setState(() {
      _updatingItemIds.add(item.id);
      _items[index] = item.copyWith(quantity: quantity);
    });

    try {
      await _cartRepository.updateQuantity(item.effectiveVariantId, quantity);
      await _refreshCartSnapshot();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _items[index] = item.copyWith(quantity: previousQuantity);
      });
      _showSnackBar(_cleanError(error));
    } finally {
      if (mounted) {
        setState(() => _updatingItemIds.remove(item.id));
      }
    }
  }

  Future<void> _toggleFavorite(int index) async {
    if (index < 0 || index >= _items.length) return;
    final item = _items[index];
    final favId = item.productId.isNotEmpty ? item.productId : item.id;
    try {
      await _favoritesController.toggle(favId);
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(_cleanError(error));
    }
  }

  Future<void> _applyCoupon() async {
    final code = _couponController.text.trim();
    if (code.isEmpty || _isApplyingCoupon) return;

    FocusScope.of(context).unfocus();
    setState(() => _isApplyingCoupon = true);

    try {
      final coupon = await _cartRepository.applyCoupon(code);
      if (!mounted) return;

      // The server saved it on the cart; GET /carts reports it from now on.
      setState(() {
        _serverCouponCode = coupon.appliedCoupon.isEmpty
            ? code
            : coupon.appliedCoupon;
        _serverCouponDiscount = coupon.discountAmount;
        _couponNotice = null;
        _couponController.clear();
      });
      _showSnackBar(localizedServerMessage(coupon.message));
    } catch (error) {
      // A refused code leaves the coupon already saved on the cart as is.
      if (!mounted) return;
      _showSnackBar(_cleanError(error));
    } finally {
      if (mounted) {
        setState(() => _isApplyingCoupon = false);
      }
    }
  }

  Future<void> _removeCoupon() async {
    if (_isApplyingCoupon) return;
    setState(() => _isApplyingCoupon = true);

    try {
      await _cartRepository.removeCoupon();
      if (!mounted) return;
      setState(() {
        _serverCouponCode = null;
        _serverCouponDiscount = 0;
        _couponNotice = null;
      });
    } catch (error) {
      if (!mounted) return;
      _showSnackBar(_cleanError(error));
    } finally {
      if (mounted) {
        setState(() => _isApplyingCoupon = false);
      }
    }
  }

  void _onFavoritesChanged() {
    if (mounted) setState(() {});
  }

  bool _isSyncingFromBadge = false;

  void _onCartBadgeChanged() {
    if (!mounted || _isSyncingFromBadge) return;
    _refreshCartSnapshot();
  }

  Future<void> _refreshCartSnapshot() async {
    _isSyncingFromBadge = true;
    try {
      final cart = await _cartRepository.getCart();
      if (!mounted) return;

      _cartBadgeController.setItems(cart.items);
      setState(() => _applyCartSnapshot(cart));
      _updateShippingFee();
    } catch (_) {
    } finally {
      if (mounted) {
        _isSyncingFromBadge = false;
      }
    }
  }

  Future<bool> _removeItem(int index) async {
    if (index < 0 || index >= _items.length) return false;
    final removedItem = _items[index];
    if (_updatingItemIds.contains(removedItem.id)) return false;

    setState(() {
      _updatingItemIds.add(removedItem.id);
      _items.removeAt(index);
    });

    try {
      await _cartRepository.removeFromCart(removedItem.effectiveVariantId);
      await _refreshCartSnapshot();
      if (!mounted) return true;
      final l10n = AppLocalizations.of(context)!;
      _showSnackBar(
        l10n.pick(
          ar: 'تم حذف ${removedItem.title} من السلة',
          en: '${removedItem.title} removed from cart',
        ),
      );
      return true;
    } catch (error) {
      if (!mounted) return false;
      setState(() {
        _items.insert(index.clamp(0, _items.length), removedItem);
      });
      _showSnackBar(_cleanError(error));
      return false;
    } finally {
      if (mounted) {
        setState(() => _updatingItemIds.remove(removedItem.id));
      }
    }
  }

  Future<void> _openCheckout() async {
    final couponCode = _activeCouponCode;
    final couponDiscount = _discount;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CartCheckoutPage(
          couponCode: couponCode,
          couponDiscount: couponDiscount,
        ),
      ),
    );

    if (!mounted || completed != true) return;

    setState(() {
      _items.clear();
      _couponNotice = null;
      _serverCouponCode = null;
      _serverCouponDiscount = 0;
      _liveShippingFee = 0;
      _couponController.clear();
    });
    _cartBadgeController.setItems(const <CartItemEntity>[]);
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message, style: GoogleFonts.cairo())),
      );
  }

  String _cleanError(Object error) {
    final message = error.toString();
    return message.startsWith('Exception: ')
        ? message.substring('Exception: '.length)
        : message;
  }
}
