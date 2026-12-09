import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/extensions/app_localizations_x.dart';
import '../../../../core/utils/app_navigation.dart';
import '../../../../core/utils/jordan_governorates.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../core/utils/location_diagnostics.dart';
import '../../../../core/widgets/common/custom_app_bar.dart';
import '../../../../core/widgets/location_picker_page.dart';
import '../../../../core/widgets/status/empty_state.dart';
import '../../../../l10n/app_localizations.dart';
import '../../data/models/saved_address_model.dart';
import '../../data/repositories/saved_addresses_repository.dart';
import '../../../auth/presentation/utils/auth_validators.dart';

part 'addresses_page_parts/addresses_page.dart';
part 'addresses_page_parts/addresses_page_state.dart';
part 'addresses_page_parts/address_card.dart';
part 'addresses_page_parts/default_badge.dart';
part 'addresses_page_parts/address_editor_sheet.dart';
part 'addresses_page_parts/address_editor_sheet_state.dart';
part 'addresses_page_parts/address_text_field.dart';
part 'addresses_page_parts/address_action.dart';
