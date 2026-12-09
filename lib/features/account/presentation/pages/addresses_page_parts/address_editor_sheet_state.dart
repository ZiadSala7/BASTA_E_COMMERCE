part of '../addresses_page.dart';

class _AddressEditorSheetState extends State<_AddressEditorSheet> {
  // Only where the map opens. No pin is saved until the customer picks one (APP-10).
  static const LatLng _mapCenter = LatLng(31.9539, 35.9106);

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelController;
  late final TextEditingController _streetController;
  // APP-9: the governorate (shipping zone name) is chosen from the list, never typed.
  String? _governorate;
  late final TextEditingController _postalCodeController;
  late final TextEditingController _countryController;
  late final TextEditingController _phoneController;
  LatLng? _location;
  late bool _isDefault;
  String? _selectedPlaceName;
  bool _isResolvingPlace = false;
  int _placeLookupGeneration = 0;

  @override
  void initState() {
    super.initState();
    final address = widget.address;
    _labelController = TextEditingController(text: address?.label ?? '');
    _streetController = TextEditingController(
      text: address?.streetAddress ?? '',
    );
    _governorate =
        JordanGovernorates.find(address?.city)?.name ??
        JordanGovernorates.find(address?.state)?.name;
    _postalCodeController = TextEditingController(
      text: address?.postalCode ?? '',
    );
    _countryController = TextEditingController(
      text: address?.country ?? 'Jordan',
    );
    _phoneController = TextEditingController(text: address?.phone ?? '');
    _location = address != null && address.hasLocation
        ? LatLng(address.latitude, address.longitude)
        : null;
    // APP-16: the switch decides; only the very first address starts as default.
    _isDefault = address?.isDefault ?? widget.isFirst;
    final location = _location;
    if (location != null) _resolvePlaceName(location);
  }

  @override
  void dispose() {
    _labelController.dispose();
    _streetController.dispose();
    _postalCodeController.dispose();
    _countryController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _chooseLocation() async {
    LocationDiagnostics.log('Address-editor location picker opened');
    final result = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => LocationPickerPage(
          initialCenter: _location ?? _mapCenter,
          selectedLocation: _location,
        ),
      ),
    );

    LocationDiagnostics.log('Address-editor location picker returned', {
      'hasSelection': result != null,
    });
    if (result == null) {
      LocationDiagnostics.log(
        'Address-editor location selection was cancelled',
      );
      return;
    }
    LocationDiagnostics.log('Address-editor location accepted');
    setState(() {
      _location = result;
      _selectedPlaceName = null;
      _isResolvingPlace = true;
    });
    _resolvePlaceName(result);
  }

  Future<void> _resolvePlaceName(LatLng location) async {
    final lookupGeneration = ++_placeLookupGeneration;
    LocationDiagnostics.log('Address reverse-geocoding started', {
      'generation': lookupGeneration,
    });
    setState(() {
      _isResolvingPlace = true;
      _selectedPlaceName = null;
    });

    try {
      final placemarks = await placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (!mounted || lookupGeneration != _placeLookupGeneration) return;

      final placeName = _placeNameFromPlacemarks(placemarks);
      setState(() {
        _selectedPlaceName = placeName;
        _isResolvingPlace = false;
      });
      LocationDiagnostics.log('Address reverse-geocoding completed', {
        'placemarkCount': placemarks.length,
        'hasPlaceName': placeName != null,
      });
    } catch (error, stackTrace) {
      if (!mounted || lookupGeneration != _placeLookupGeneration) return;
      LocationDiagnostics.logError(
        'Address reverse-geocoding failed',
        error,
        stackTrace,
      );
      setState(() {
        _selectedPlaceName = null;
        _isResolvingPlace = false;
      });
    }
  }

  String? _placeNameFromPlacemarks(List<Placemark> placemarks) {
    if (placemarks.isEmpty) return null;
    final p = placemarks.first;
    final parts = <String>[
      if (p.street != null && p.street!.isNotEmpty) p.street!,
      if (p.subLocality != null && p.subLocality!.isNotEmpty) p.subLocality!,
      if (p.locality != null && p.locality!.isNotEmpty) p.locality!,
    ];
    return parts.isEmpty ? null : parts.join(', ');
  }

  void _save() {
    if (_formKey.currentState?.validate() != true) return;

    final existing = widget.address;
    Navigator.of(context).pop(
      SavedAddressModel(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        label: _labelController.text.trim(),
        streetAddress: _streetController.text.trim(),
        city: _governorate ?? '',
        state: '',
        postalCode: _postalCodeController.text.trim(),
        country: _countryController.text.trim(),
        phone: _phoneController.text.trim(),
        latitude: _location?.latitude ?? 0,
        longitude: _location?.longitude ?? 0,
        isDefault: _isDefault,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + viewInsets.bottom),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.address == null
                    ? l10n.pick(ar: 'إضافة عنوان', en: 'Add address')
                    : l10n.pick(ar: 'تعديل العنوان', en: 'Edit address'),
                style: GoogleFonts.cairo(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              _AddressTextField(
                controller: _labelController,
                label: l10n.pick(ar: 'اسم العنوان', en: 'Address name'),
                hint: l10n.pick(ar: 'المنزل، العمل...', en: 'Home, work...'),
              ),
              _AddressTextField(
                controller: _streetController,
                label: l10n.pick(ar: 'العنوان التفصيلي', en: 'Street address'),
                hint: l10n.pick(
                  ar: 'الشارع، المبنى، رقم الشقة',
                  en: 'Street, building, apartment',
                ),
                minLines: 2,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: DropdownButtonFormField<String>(
                  initialValue: _governorate,
                  isExpanded: true,
                  items: [
                    for (final governorate in JordanGovernorates.all)
                      DropdownMenuItem(
                        value: governorate.name,
                        child: Text(governorate.label(isArabic: l10n.isArabic)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _governorate = value),
                  validator: (value) => value == null
                      ? l10n.pick(
                          ar: 'اختر المحافظة',
                          en: 'Choose the governorate',
                        )
                      : null,
                  decoration: InputDecoration(
                    labelText: l10n.pick(ar: 'المحافظة', en: 'Governorate'),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: _AddressTextField(
                      controller: _postalCodeController,
                      label: l10n.pick(ar: 'الرمز البريدي', en: 'Postal code'),
                      requiredField: false,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _AddressTextField(
                      controller: _countryController,
                      label: l10n.pick(ar: 'الدولة', en: 'Country'),
                    ),
                  ),
                ],
              ),
              _AddressTextField(
                controller: _phoneController,
                label: l10n.pick(ar: 'رقم الهاتف', en: 'Phone number'),
                keyboardType: TextInputType.phone,
                requiredField: false,
                validator: (value) => AuthValidators.phone(value, l10n),
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                onPressed: _chooseLocation,
                icon: const Icon(Icons.map_outlined),
                label: Text(
                  _isResolvingPlace
                      ? l10n.pick(
                          ar: 'جارٍ تحديد الموقع...',
                          en: 'Resolving location...',
                        )
                      : _location == null
                      ? l10n.pick(
                          ar: 'تحديد الموقع على الخريطة (اختياري)',
                          en: 'Pin the location on the map (optional)',
                        )
                      : _selectedPlaceName != null
                      ? '${l10n.pick(ar: 'الموقع على الخريطة', en: 'Map location')} — $_selectedPlaceName'
                      : '${l10n.pick(ar: 'الموقع على الخريطة', en: 'Map location')} '
                            '(${_location!.latitude.toStringAsFixed(4)}, ${_location!.longitude.toStringAsFixed(4)})',
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
                title: Text(
                  l10n.pick(
                    ar: 'استخدام كعنوان افتراضي',
                    en: 'Use as default address',
                  ),
                  style: GoogleFonts.cairo(fontWeight: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(l10n.pick(ar: 'حفظ العنوان', en: 'Save address')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
