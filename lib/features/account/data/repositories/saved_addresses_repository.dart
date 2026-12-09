import '../../../../core/api/api_error.dart';
import '../datasources/saved_addresses_local_datasource.dart';
import '../datasources/saved_addresses_remote_datasource.dart';
import '../models/saved_address_model.dart';

/// Saved addresses live on the server (`/api/addresses`), so they follow the
/// account to other devices. The server has no phone or map pin, so those
/// stay on this device, kept by address id in the local cache. The cache is
/// also what screens read when the server cannot be reached.
class SavedAddressesRepository {
  const SavedAddressesRepository({
    required SavedAddressesRemoteDataSource remoteDataSource,
  }) : _remote = remoteDataSource;

  final SavedAddressesRemoteDataSource _remote;

  static final RegExp _serverId = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Addresses saved before the app used the server have local ids.
  static bool isServerId(String id) => _serverId.hasMatch(id.trim());

  /// The last addresses read from (or saved to) the server.
  List<SavedAddressModel> cached() => SavedAddressesLocalDataSource.load();

  /// Reads the server list, after uploading addresses that only exist on
  /// this device. Throws when the server cannot be reached.
  Future<List<SavedAddressModel>> load() async {
    for (final address in cached()) {
      if (!isServerId(address.id)) await save(address);
    }

    final extras = {for (final address in cached()) address.id: address};
    final addresses = (await _remote.fetchAll())
        .map((row) => _fromApi(row, extras[row['id']?.toString()]))
        .where((address) => address.id.isNotEmpty)
        .toList();
    await SavedAddressesLocalDataSource.saveAll(addresses);
    return cached();
  }

  /// [load], or the cached list when the server cannot be reached.
  Future<List<SavedAddressModel>> loadOrCached() async {
    try {
      return await load();
    } catch (_) {
      return cached();
    }
  }

  /// Creates or updates [address] on the server and returns it with its
  /// server id.
  Future<SavedAddressModel> save(SavedAddressModel address) async {
    final body = _toApi(address);
    final row = isServerId(address.id)
        ? await _remote.update(address.id, body)
        : await _remote.create(body);
    final saved = _fromApi(row, address);
    if (!isServerId(saved.id)) throw Exception(unexpectedErrorMessage());

    if (saved.id != address.id) {
      await SavedAddressesLocalDataSource.delete(address.id);
    }
    await SavedAddressesLocalDataSource.upsert(saved);
    if (saved.isDefault) {
      await SavedAddressesLocalDataSource.setDefault(saved.id);
    }
    return saved;
  }

  Future<void> delete(String id) async {
    if (isServerId(id)) await _remote.delete(id);
    await SavedAddressesLocalDataSource.delete(id);
  }

  Future<void> setDefault(String id) async {
    if (isServerId(id)) {
      await _remote.update(id, const {'isDefaultShipping': true});
    }
    await SavedAddressesLocalDataSource.setDefault(id);
  }

  static Map<String, dynamic> _toApi(SavedAddressModel address) {
    final label = address.label.trim();
    final postalCode = address.postalCode.trim();
    final country = address.country.trim();
    return {
      if (label.isNotEmpty) 'name': label,
      'streetAddress': address.streetAddress.trim(),
      'city': address.city.trim(),
      'state': address.state.trim().isNotEmpty
          ? address.state.trim()
          : address.city.trim(),
      // The editor leaves it optional; the server requires one.
      'postalCode': postalCode.isNotEmpty
          ? postalCode
          : SavedAddressModel.defaultPostalCode,
      'country': country.isNotEmpty ? country : 'Jordan',
      'isDefaultShipping': address.isDefault,
    };
  }

  /// [local] supplies what the server does not keep: phone and map pin.
  static SavedAddressModel _fromApi(
    Map<String, dynamic> row,
    SavedAddressModel? local,
  ) {
    String text(String key) => row[key]?.toString().trim() ?? '';
    return SavedAddressModel(
      id: text('id'),
      label: text('name'),
      streetAddress: text('streetAddress'),
      city: text('city'),
      state: text('state'),
      postalCode:
          text('postalCode') == SavedAddressModel.defaultPostalCode &&
              (local?.postalCode.trim().isEmpty ?? true)
          ? ''
          : text('postalCode'),
      country: text('country'),
      phone: local?.phone ?? '',
      latitude: local?.latitude ?? 0,
      longitude: local?.longitude ?? 0,
      isDefault: row['isDefaultShipping'] == true,
    );
  }
}
