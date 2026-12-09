part of '../cart_checkout_page.dart';

class _CartCheckoutPageState extends State<CartCheckoutPage> {
  static const LatLng _initialDeliveryLocation = LatLng(31.9539, 35.9106);

  late final CartRepository _cartRepository;
  late final OrdersRepository _ordersRepository;
  late final CartBadgeController _cartBadgeController;
  late final CalculateShippingUseCase _calculateShipping;
  late final TextEditingController _phoneController;
  final List<CartItemEntity> _items = <CartItemEntity>[];
  final List<SavedAddressModel> _savedAddresses = <SavedAddressModel>[];
  final Set<String> _stockIssueProductIds = <String>{};

  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _errorMessage;
  int _selectedPaymentMethod = 1;
  LatLng? _selectedDeliveryLocation;
  String? _selectedAddressId;

  /// Null until the server quotes shipping for the chosen address.
  double? _liveShippingFee;
  int _shippingRequestGeneration = 0;
  String? _lastShippingRequestKey;
  bool? _shippingAvailable;

  /// City/street the current shipping fee was quoted for. A pinned location
  /// must be submitted with these, or the server prices a different zone.
  String? _quotedCity;
  String? _quotedStreet;

  /// Coupon the server reports on the cart, used when the page was opened
  /// without one (e.g. "Buy now" or the /checkout route).
  String? _cartCouponCode;
  double _cartCouponDiscount = 0;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _cartRepository = sl<CartRepository>();
    _ordersRepository = sl<OrdersRepository>();
    _cartBadgeController = sl<CartBadgeController>();
    _calculateShipping = sl<CalculateShippingUseCase>();
    _loadCart();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          const _CheckoutHeader(),
          Expanded(child: _buildBody(l10n)),
        ],
      ),
      bottomNavigationBar: _items.isEmpty || _isLoading || _errorMessage != null
          ? null
          : _CheckoutActionBar(
              total: _total,
              shippingPending: _shipping == null,
              isLoading: _isSubmitting,
              isEnabled: _shippingAvailable == true,
              onPay: _continuePayment,
            ),
    );
  }

  Widget _buildBody(AppLocalizations l10n) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return EmptyState(
        icon: Icons.error_outline_rounded,
        title: l10n.pick(ar: 'تعذر تحميل الطلب', en: 'Could not load order'),
        message: _errorMessage,
        actionLabel: l10n.tryAgain,
        onActionTap: _loadCart,
      );
    }

    if (_items.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: l10n.cart,
        message: l10n.pick(
          ar: 'السلة فارغة. أضف منتجات قبل المتابعة للدفع.',
          en: 'Your cart is empty. Add products before checkout.',
        ),
        actionLabel: l10n.shopNow,
        onActionTap: () => AppNavigation.popOrGo(context),
      );
    }

    final stores = _stores;

    return RefreshIndicator(
      onRefresh: _loadCart,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 140),
        children: [
          _CheckoutStatusCard(
            itemCount: _itemCount,
            storeCount: stores.where((store) => store.hasStoreName).length,
          ),
          const SizedBox(height: 14),
          for (final store in stores) ...[
            _StoreOrderSection(
              storeName: store.storeName,
              items: store.items,
              stockIssueProductIds: _stockIssueProductIds,
            ),
            const SizedBox(height: 12),
          ],
          _PaymentMethodsPanel(
            selectedIndex: _selectedPaymentMethod,
            onSelected: (index) =>
                setState(() => _selectedPaymentMethod = index),
          ),
          const SizedBox(height: 12),
          _SavedAddressesPanel(
            addresses: _savedAddresses,
            selectedAddressId: _selectedAddressId,
            onSelected: (address) {
              setState(() {
                _selectedAddressId = address.id;
                if (address.hasLocation) {
                  _selectedDeliveryLocation = LatLng(
                    address.latitude,
                    address.longitude,
                  );
                }
                if (address.phone.trim().isNotEmpty) {
                  _phoneController.text = address.phone.trim();
                }
              });
              _updateShippingFee();
            },
            onManageAddresses: _openAddressesManager,
          ),
          const SizedBox(height: 12),
          _DeliveryLocationPanel(
            selectedLocation: _selectedDeliveryLocation,
            initialLocation:
                _selectedDeliveryLocation ?? _initialDeliveryLocation,
            onLocationSelected: (location) {
              setState(() {
                _selectedAddressId = null;
                _selectedDeliveryLocation = location;
              });
              _updateShippingFee();
            },
          ),
          const SizedBox(height: 12),
          _PhoneInputPanel(controller: _phoneController),
          const SizedBox(height: 12),
          _TotalsPanel(
            subtotal: _subtotal,
            shipping: _shipping,
            shippingUnavailable: _shippingAvailable == false,
            couponCode: _couponCode,
            discount: _couponDiscount,
            total: _total,
          ),
        ],
      ),
    );
  }

  Future<void> _loadCart() async {
    _lastShippingRequestKey = null;
    _shippingAvailable = null;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final cart = await _cartRepository.getCart();
      final items = cart.items;
      final addresses = await sl<SavedAddressesRepository>().loadOrCached();
      final selectedAddressId = _resolveSelectedAddressId(addresses);
      UserEntity? currentUser;
      try {
        currentUser = await sl<GetCurrentUserUseCase>()();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _items
          ..clear()
          ..addAll(items);
        _cartCouponCode = cart.appliedCouponCode;
        _cartCouponDiscount = cart.couponDiscount;
        _savedAddresses
          ..clear()
          ..addAll(addresses);
        _selectedAddressId = selectedAddressId;
        final selectedAddress = _selectedSavedAddress;
        if (selectedAddress != null && selectedAddress.hasLocation) {
          _selectedDeliveryLocation = LatLng(
            selectedAddress.latitude,
            selectedAddress.longitude,
          );
          if (selectedAddress.phone.trim().isNotEmpty &&
              _phoneController.text.trim().isEmpty) {
            _phoneController.text = selectedAddress.phone.trim();
          }
        }
        if (_phoneController.text.trim().isEmpty &&
            currentUser?.phone != null &&
            currentUser!.phone!.trim().isNotEmpty) {
          _phoneController.text = currentUser.phone!.trim();
        }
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

  Future<void> _updateShippingFee() async {
    final requestGeneration = ++_shippingRequestGeneration;
    final address = _selectedSavedAddress;
    final deliveryLocation = _selectedDeliveryLocation;
    LocationDiagnostics.log('Shipping fee update started', {
      'generation': requestGeneration,
      'hasSavedAddress': address != null,
      'hasDeliveryLocation': deliveryLocation != null,
    });
    String city = (address != null && address.city.isNotEmpty)
        ? address.city
        : '';
    String? street = address?.street;

    if (city.isEmpty && deliveryLocation != null) {
      LocationDiagnostics.log('Shipping city lookup started', {
        'generation': requestGeneration,
      });
      try {
        final placemarks = await placemarkFromCoordinates(
          deliveryLocation.latitude,
          deliveryLocation.longitude,
        );
        if (requestGeneration != _shippingRequestGeneration) {
          LocationDiagnostics.log('Shipping city lookup superseded', {
            'generation': requestGeneration,
          });
          return;
        }
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          city =
              p.locality ??
              p.subAdministrativeArea ??
              p.administrativeArea ??
              '';
          street ??= p.street;
        }
        LocationDiagnostics.log('Shipping city lookup completed', {
          'generation': requestGeneration,
          'placemarkCount': placemarks.length,
          'hasCity': city.isNotEmpty,
          'hasStreet': street?.isNotEmpty ?? false,
        });
      } catch (error, stackTrace) {
        LocationDiagnostics.logError(
          'Shipping city lookup failed',
          error,
          stackTrace,
        );
      }
    }

    // Reverse geocoding can return Arabic city names while the shipping API
    // stores its zones using their canonical English names.
    city = _normalizeShippingCity(city);
    if (city.isEmpty) {
      _quotedCity = null;
      _quotedStreet = null;
      if (mounted) setState(() => _shippingAvailable = null);
      return;
    }

    final requestKey = '${city.trim().toLowerCase()}|${street?.trim() ?? ''}';
    if (_lastShippingRequestKey == requestKey && _shippingAvailable != null) {
      LocationDiagnostics.log(
        'Shipping rate request skipped for unchanged address',
        {'generation': requestGeneration, 'city': city},
      );
      return;
    }
    _lastShippingRequestKey = requestKey;
    if (mounted) {
      setState(() => _shippingAvailable = null);
    }

    try {
      LocationDiagnostics.log('Shipping rate request started', {
        'generation': requestGeneration,
        'city': city,
        'hasStreet': street?.isNotEmpty ?? false,
      });
      final rate = await _calculateShipping(city: city, streetAddress: street);
      if (!mounted || requestGeneration != _shippingRequestGeneration) {
        LocationDiagnostics.log('Shipping rate response discarded', {
          'generation': requestGeneration,
          'isMounted': mounted,
        });
        return;
      }
      setState(() {
        _liveShippingFee = rate.shippingFee;
        _shippingAvailable = true;
        _quotedCity = city;
        _quotedStreet = street;
      });
      LocationDiagnostics.log('Shipping rate request succeeded', {
        'generation': requestGeneration,
        'shippingFee': rate.shippingFee,
      });
    } catch (error, stackTrace) {
      if (!mounted || requestGeneration != _shippingRequestGeneration) return;
      LocationDiagnostics.logError(
        'Shipping rate request failed',
        error,
        stackTrace,
      );
      setState(() {
        _shippingAvailable = false;
        _liveShippingFee = null;
      });
      _showSnackBar(_cleanError(error));
    }
  }

  String _normalizeShippingCity(String city) {
    final normalized = city.trim().toLowerCase().replaceAll('ـ', '');
    switch (normalized) {
      case 'عمّان':
      case 'عمان':
      case 'amman':
        return 'Amman';
      default:
        return city.trim();
    }
  }

  Future<void> _continuePayment() async {
    final l10n = AppLocalizations.of(context)!;
    final deliveryLocation = _selectedDeliveryLocation;
    final selectedAddress = _selectedSavedAddress;

    if (_isSubmitting) return;

    if (_shippingAvailable != true ||
        (selectedAddress == null && (_quotedCity ?? '').isEmpty)) {
      _showSnackBar(
        l10n.pick(
          ar: 'تعذر تأكيد تكلفة الشحن لهذه المنطقة. يرجى اختيار عنوان أو منطقة مدعومة ثم المحاولة مرة أخرى.',
          en: 'Shipping is not available for this area. Please choose a supported address and try again.',
        ),
      );
      return;
    }

    if (selectedAddress == null && deliveryLocation == null) {
      _showSnackBar(
        l10n.pick(
          ar: 'يرجى تحديد موقع التوصيل على الخريطة قبل إتمام الشراء.',
          en: 'Please choose an address or delivery location before checkout.',
        ),
      );
      return;
    }

    final phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.replaceAll(RegExp(r'\D'), '').length < 8) {
      _showSnackBar(
        l10n.pick(
          ar: 'يرجى إدخال رقم هاتف صالح للتوصيل (8 أرقام على الأقل).',
          en: 'Please enter a valid mobile number for delivery (at least 8 digits).',
        ),
      );
      return;
    }

    final addressPayload = selectedAddress != null
        ? {
            ...selectedAddress.toCheckoutPayload(),
            'city': _normalizeShippingCity(selectedAddress.city),
            'phone': phone,
          }
        : _addressPayload(deliveryLocation!, phone: phone);

    setState(() => _isSubmitting = true);

    try {
      final checkout = await _ordersRepository.checkout(
        address: addressPayload,
        paymentMethod: _selectedPaymentMethod == 1 ? 'CARD' : 'COD',
        couponCode: _couponCode,
      );

      if (!mounted) return;

      if (_selectedPaymentMethod == 1) {
        final session = checkout.paymentSession;
        if (session == null ||
            !session.isValid ||
            checkout.order.id.trim().isEmpty ||
            checkout.order.total <= 0) {
          if (checkout.order.id.trim().isNotEmpty) {
            try {
              await _ordersRepository.cancelPayment(checkout.order.id);
            } catch (_) {}
          }
          setState(() => _isSubmitting = false);
          if (!mounted) return;
          _showSnackBar(
            l10n.pick(
              ar: 'حدث خطأ في إنشاء جلسة الدفع، يرجى المحاولة مرة أخرى.',
              en: 'Failed to create payment session, please try again.',
            ),
          );
          return;
        }

        final result = await Navigator.of(context).push<PaymentWebViewResult>(
          MaterialPageRoute(
            builder: (_) => PaymentWebViewPage(
              orderId: checkout.order.id,
              totalAmount: checkout.order.total,
              session: session,
            ),
          ),
        );

        if (!mounted) return;

        // B. Payment Cancelled (cancelCallback)
        if (result == null ||
            result.outcome == PaymentWebViewOutcome.cancelled) {
          try {
            await _ordersRepository.cancelPayment(checkout.order.id);
          } catch (_) {}
          setState(() => _isSubmitting = false);
          _showSnackBar(
            l10n.pick(
              ar: 'تم إلغاء عملية الدفع.',
              en: 'Payment was cancelled.',
            ),
          );
          return;
        }

        // C. Payment Error (errorCallback)
        if (result.outcome == PaymentWebViewOutcome.failed) {
          try {
            await _ordersRepository.cancelPayment(checkout.order.id);
          } catch (_) {}
          setState(() => _isSubmitting = false);
          _showSnackBar(
            l10n.pick(
              ar: 'حدث خطأ في بوابة الدفع، يرجى المحاولة مرة أخرى.',
              en: 'A payment gateway error occurred, please try again.',
            ),
          );
          return;
        }

        // A. Payment Success (completeCallback)
        // The resultIndicator check is informational only: the card may
        // already be charged, so reporting "failed" here invites a second
        // payment. The server-to-server verify below is authoritative.
        _logIndicatorMismatch(
          expected: session.successIndicator,
          actual: result.resultIndicator,
        );

        try {
          // Tell the backend to verify the transaction with Mastercard server-to-server
          final verifiedOrder = await _ordersRepository.verifyPayment(
            checkout.order.id,
          );
          final paymentStatus = verifiedOrder.paymentStatus
              .trim()
              .toUpperCase();
          if (paymentStatus.isNotEmpty &&
              paymentStatus != 'PAID' &&
              paymentStatus != 'SUCCESS' &&
              paymentStatus != 'COMPLETED' &&
              paymentStatus != 'PLACED') {
            throw StateError('Payment is not confirmed yet.');
          }
        } catch (_) {
          if (!mounted) return;
          setState(() => _isSubmitting = false);
          await _clearLocalCartState();
          if (!mounted) return;
          await _showOrderResultDialog(
            success: false,
            verificationPending: true,
            message: l10n.pick(
              ar: 'قد تكون عملية الدفع اكتملت، لكن تعذر تأكيدها مع الخادم الآن. لا تحاول الدفع مرة أخرى. راجع حالة الطلب من صفحة الطلبات.',
              en: 'Your payment may have completed, but the server could not confirm it yet. Do not pay again. Check this order from the orders page.',
            ),
          );
          return;
        }
      }

      if (!mounted) return;
      await _clearLocalCartState();
      if (!mounted) return;
      await _showOrderResultDialog(success: true);
    } catch (error) {
      if (!mounted) return;
      _highlightStockIssue(error);
      setState(() => _isSubmitting = false);
      await _showOrderResultDialog(success: false, message: _cleanError(error));
    }
  }

  void _logIndicatorMismatch({
    required String expected,
    required String? actual,
  }) {
    final normalizedExpected = expected.trim();
    final normalizedActual = (actual ?? '').trim();
    if (normalizedExpected.isEmpty || normalizedActual.isEmpty) return;
    if (normalizedActual != normalizedExpected) {
      debugPrint(
        '[Payment] resultIndicator does not match the session; relying on server verification.',
      );
    }
  }

  void _highlightStockIssue(Object error) {
    if (error is! CheckoutException || !error.isInsufficientStock) return;

    final productId = error.productId;
    if (productId == null) return;

    setState(() {
      _stockIssueProductIds.add(productId);
    });
  }

  Future<void> _clearLocalCartState() async {
    // The backend empties the cart during checkout and has no
    // DELETE /api/carts route, so only local state is reset here and the
    // badge is re-read from the server.
    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _items.clear();
      _stockIssueProductIds.clear();
    });
    _cartBadgeController.setItems(const <CartItemEntity>[]);
    unawaited(_cartBadgeController.refresh());
  }

  Future<void> _openAddressesManager() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddressesPage()));
    if (!mounted) return;

    final addresses = sl<SavedAddressesRepository>().cached();
    setState(() {
      _savedAddresses
        ..clear()
        ..addAll(addresses);
      _selectedAddressId = _resolveSelectedAddressId(addresses);
      final selectedAddress = _selectedSavedAddress;
      if (selectedAddress != null && selectedAddress.hasLocation) {
        _selectedDeliveryLocation = LatLng(
          selectedAddress.latitude,
          selectedAddress.longitude,
        );
      }
    });
    _updateShippingFee();
  }

  Map<String, dynamic> _addressPayload(LatLng location, {String? phone}) {
    final coordinates =
        '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}';
    final quotedStreet = _quotedStreet?.trim() ?? '';
    final street = quotedStreet.isNotEmpty
        ? '$quotedStreet ($coordinates)'
        : 'Pinned delivery location: $coordinates';
    // _continuePayment only gets here once shipping was quoted for a city.
    final city = _quotedCity ?? '';
    final resolvedPhone = phone ?? _phoneController.text.trim();

    return {
      'streetAddress': street,
      'city': city,
      'state': city,
      // Kept from the previous payload: the API may reject an empty value.
      'postalCode': '11183',
      'country': 'Jordan',
      'phone': resolvedPhone,
      'latitude': location.latitude,
      'longitude': location.longitude,
    };
  }

  Future<void> _showOrderResultDialog({
    required bool success,
    String? message,
    bool verificationPending = false,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final color = success
        ? AppColors.primaryFor(context)
        : verificationPending
        ? const Color(0xFFF59E0B)
        : const Color(0xFFE53935);

    await showDialog<void>(
      context: context,
      barrierDismissible: success || verificationPending,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          success
              ? Icons.check_circle_rounded
              : verificationPending
              ? Icons.schedule_rounded
              : Icons.error_outline_rounded,
          color: color,
          size: 42,
        ),
        title: Text(
          success
              ? l10n.pick(ar: 'تم تأكيد الطلب', en: 'Order confirmed')
              : verificationPending
              ? l10n.pick(
                  ar: 'تأكيد الدفع قيد الانتظار',
                  en: 'Payment confirmation pending',
                )
              : l10n.pick(ar: 'فشلت عملية الدفع', en: 'Payment failed'),
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w900),
        ),
        content: Text(
          success
              ? (message ??
                    l10n.pick(
                      ar: 'تم إنشاء طلبك بنجاح. يمكنك متابعته من صفحة الطلبات.',
                      en: 'Your order was created successfully. You can follow it from the orders page.',
                    ))
              : (message ??
                    l10n.pick(
                      ar: 'يرجى المحاولة مرة أخرى.',
                      en: 'Please try again.',
                    )),
          textAlign: TextAlign.center,
          style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (!success && !verificationPending)
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(l10n.pick(ar: 'إعادة المحاولة', en: 'Try again')),
            ),
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (success || verificationPending) {
                AppEvents.notifyOrdersChanged(); // APP-12
                Navigator.of(context).pop(true);
              }
            },
            child: Text(
              success || verificationPending
                  ? l10n.pick(ar: 'تم', en: 'Done')
                  : l10n.pick(ar: 'حسنا', en: 'OK'),
            ),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<_CheckoutStoreGroup> get _stores {
    final grouped = <String, _CheckoutStoreGroup>{};
    for (final item in _items) {
      final slug = item.storeSlug?.trim();
      final name = item.storeName.trim();
      final key = slug != null && slug.isNotEmpty
          ? slug
          : name.isNotEmpty
          ? name
          : 'unknown-store';
      grouped
          .putIfAbsent(
            key,
            () =>
                _CheckoutStoreGroup(storeName: name, items: <CartItemEntity>[]),
          )
          .items
          .add(item);
    }
    return grouped.values.toList(growable: false);
  }

  int get _itemCount =>
      _items.fold<int>(0, (total, item) => total + item.quantity);

  double get _subtotal => _items.fold<double>(
    0,
    (total, item) => total + (item.activePrice * item.quantity),
  );

  /// Null while no confirmed quote exists, so no placeholder fee is shown.
  double? get _shipping {
    if (_items.isEmpty) return 0;
    return _shippingAvailable == true ? _liveShippingFee : null;
  }

  bool get _hasPassedCoupon => (widget.couponCode?.trim() ?? '').isNotEmpty;

  String? get _couponCode {
    final code = _hasPassedCoupon ? widget.couponCode : _cartCouponCode;
    final trimmed = code?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }

  double get _couponDiscount =>
      _hasPassedCoupon ? widget.couponDiscount : _cartCouponDiscount;

  double get _total => (_subtotal + (_shipping ?? 0) - _couponDiscount)
      .clamp(0, double.infinity)
      .toDouble();

  SavedAddressModel? get _selectedSavedAddress {
    final selectedId = _selectedAddressId;
    if (selectedId == null) return null;

    for (final address in _savedAddresses) {
      if (address.id == selectedId) return address;
    }

    return null;
  }

  String? _resolveSelectedAddressId(List<SavedAddressModel> addresses) {
    if (addresses.isEmpty) return null;

    final selectedId = _selectedAddressId;
    if (selectedId != null &&
        addresses.any((address) => address.id == selectedId)) {
      return selectedId;
    }

    for (final address in addresses) {
      if (address.isDefault) return address.id;
    }

    return addresses.first.id;
  }

  String _cleanError(Object error) {
    return error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  }
}
