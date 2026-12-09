part of '../addresses_page.dart';

class _AddressEditorSheet extends StatefulWidget {
  const _AddressEditorSheet({this.address, this.isFirst = false});

  final SavedAddressModel? address;

  /// The customer has no address yet: this one starts as the default.
  final bool isFirst;

  @override
  State<_AddressEditorSheet> createState() => _AddressEditorSheetState();
}
