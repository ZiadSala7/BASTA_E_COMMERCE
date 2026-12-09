import 'package:flutter/foundation.dart';

/// Small app-wide signals between screens that stay alive in the main tabs.
abstract final class AppEvents {
  /// Bumped when the customer's orders may have changed (an order was placed,
  /// or the orders tab was opened), so the orders list reloads (APP-12).
  static final ValueNotifier<int> ordersChanged = ValueNotifier<int>(0);

  static void notifyOrdersChanged() => ordersChanged.value++;
}
