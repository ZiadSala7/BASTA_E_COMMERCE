import '../../features/cart/domain/services/cart_badge_controller.dart';
import '../../features/favorites/domain/services/favorites_controller.dart';
import '../../features/notifications/domain/services/notifications_controller.dart';
import '../cache/cache_helper.dart';
import '../cache/cache_keys.dart';
import '../di/service_locator.dart';

/// Removes everything tied to the signed-in user that outlives the JWT:
/// saved delivery addresses (phones, coordinates), the push token, and the
/// in-memory cart / favorites / notification badges.
Future<void> clearUserSessionData() async {
  try {
    await CacheHelper.remove(CacheKeys.savedAddresses);
  } catch (_) {}

  if (sl.isRegistered<CartBadgeController>()) {
    sl<CartBadgeController>().setCount(0);
  }
  if (sl.isRegistered<FavoritesController>()) {
    sl<FavoritesController>().reset();
  }
  if (sl.isRegistered<NotificationsController>()) {
    await sl<NotificationsController>().resetForLogout();
  }
}
