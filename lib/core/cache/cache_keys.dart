class CacheKeys {
  CacheKeys._();

  static const String themeMode = 'themeMode';
  static const String appLanguage = 'appLanguage';
  static const String savedAddresses = 'savedAddresses';

  /// Device-level fact: the OS notification prompt was already shown on this
  /// install. Kept on logout so a denial is never re-prompted.
  static const String notificationPermissionRequested =
      'notificationPermissionRequested';
}
