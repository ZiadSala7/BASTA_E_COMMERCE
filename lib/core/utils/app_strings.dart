import 'package:flutter/widgets.dart';

import '../../l10n/app_localizations.dart';
import '../cache/cache_helper.dart';
import '../managers/language_state.dart';

/// The app's strings in the chosen language, for code that has no
/// [BuildContext] (data sources, repositories, cubits). Arabic by default,
/// also when preferences are not ready yet (very early startup or tests).
AppLocalizations appStrings() =>
    lookupAppLocalizations(Locale(appLanguageCode()));

/// 'ar' or 'en': the language the customer chose in the app.
String appLanguageCode() {
  try {
    return CacheHelper.getLanguage() == AppLanguage.english ? 'en' : 'ar';
  } catch (_) {
    return 'ar';
  }
}
