part of '../addresses_page.dart';

class _AddressesPageState extends State<AddressesPage> {
  late final SavedAddressesRepository _repository;
  List<SavedAddressModel> _addresses = const [];
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _repository = sl<SavedAddressesRepository>();
    _addresses = _repository.cached();
    _refreshFromServer();
  }

  void _showCached() {
    setState(() => _addresses = _repository.cached());
  }

  Future<void> _refreshFromServer() async {
    await _run(() async {
      final addresses = await _repository.load();
      if (mounted) setState(() => _addresses = addresses);
    });
  }

  /// Runs a server call; on failure shows why and keeps the cached list.
  Future<void> _run(Future<void> Function() action) async {
    setState(() => _isBusy = true);
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              error.toString().replaceFirst(RegExp(r'^Exception:\s*'), ''),
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _openEditor([SavedAddressModel? address]) async {
    final result = await showModalBottomSheet<SavedAddressModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) =>
          _AddressEditorSheet(address: address, isFirst: _addresses.isEmpty),
    );

    if (result == null || !mounted) return;

    await _run(() => _repository.save(result));
    if (!mounted) return;
    _showCached();
  }

  Future<void> _deleteAddress(SavedAddressModel address) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.pick(ar: 'حذف العنوان', en: 'Delete address')),
        content: Text(
          l10n.pick(
            ar: 'هل تريد حذف هذا العنوان؟',
            en: 'Do you want to delete this address?',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.pick(ar: 'إلغاء', en: 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.pick(ar: 'حذف', en: 'Delete')),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await _run(() => _repository.delete(address.id));
    if (!mounted) return;
    _showCached();
  }

  Future<void> _setDefault(SavedAddressModel address) async {
    await _run(() => _repository.setDefault(address.id));
    if (!mounted) return;
    _showCached();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: CustomAppBar(
        title: l10n.addresses,
        centerTitle: true,
        showSearch: false,
        leading: IconButton(
          onPressed: () => AppNavigation.popOrGo(context),
          icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isBusy ? null : () => _openEditor(),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text(l10n.pick(ar: 'إضافة عنوان', en: 'Add address')),
      ),
      body: _isBusy && _addresses.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _addresses.isEmpty
          ? EmptyState(
              icon: Icons.location_on_outlined,
              title: l10n.pick(ar: 'لا توجد عناوين', en: 'No addresses yet'),
              message: l10n.pick(
                ar: 'أضف عنوان توصيل لاستخدامه عند تأكيد الطلب.',
                en: 'Add a delivery address to use when confirming orders.',
              ),
              actionLabel: l10n.pick(ar: 'إضافة عنوان', en: 'Add address'),
              onActionTap: () => _openEditor(),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 96),
              itemCount: _addresses.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final address = _addresses[index];
                return _AddressCard(
                  address: address,
                  onEdit: () => _openEditor(address),
                  onDelete: () => _deleteAddress(address),
                  onSetDefault: address.isDefault
                      ? null
                      : () => _setDefault(address),
                );
              },
            ),
    );
  }
}
