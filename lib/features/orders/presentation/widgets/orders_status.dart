import 'package:flutter/material.dart';

import '../../../../core/extensions/app_localizations_x.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../l10n/app_localizations.dart';

enum OrdersStatusFilter { all, pending, delivering, delivered }

/// CANCELLED (by the customer, the store or an expired card payment) and
/// FAILED orders.
bool isCancelledOrderStatus(String status) {
  final value = _normalized(status);
  return value.contains('cancel') || value == 'failed';
}

/// Tab an order is listed under. Cancelled orders have no tab of their
/// own: they are listed under "All" only.
OrdersStatusFilter orderStatusFilter(String status) {
  final value = _normalized(status);
  if (isCancelledOrderStatus(status)) return OrdersStatusFilter.all;
  if (value.contains('delivered') ||
      value.contains('completed') ||
      value.contains('complete')) {
    return OrdersStatusFilter.delivered;
  }
  if (value.contains('deliver') ||
      value.contains('shipping') ||
      value.contains('shipped') ||
      value.contains('outfordelivery') ||
      value.contains('processing') ||
      value.contains('confirmed')) {
    return OrdersStatusFilter.delivering;
  }
  return OrdersStatusFilter.pending;
}

String orderStatusLabel(AppLocalizations l10n, String status) {
  if (isCancelledOrderStatus(status)) {
    return l10n.pick(ar: 'ملغى', en: 'Cancelled');
  }
  return switch (orderStatusFilter(status)) {
    OrdersStatusFilter.delivered => l10n.delivered,
    OrdersStatusFilter.delivering => l10n.delivering,
    OrdersStatusFilter.pending => l10n.pending,
    OrdersStatusFilter.all => status.isEmpty ? l10n.pending : status,
  };
}

Color orderStatusColor(BuildContext context, String status) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  if (isCancelledOrderStatus(status)) {
    return isDark ? Colors.red.shade300 : Colors.red.shade700;
  }

  return switch (orderStatusFilter(status)) {
    OrdersStatusFilter.delivered => AppColors.primaryFor(context),
    OrdersStatusFilter.delivering =>
      isDark ? const Color(0xFFFFB74D) : Colors.orange,
    OrdersStatusFilter.pending =>
      isDark ? const Color(0xFF8AB4F8) : Colors.blue,
    OrdersStatusFilter.all =>
      isDark ? AppColors.darkTextSecondary : Colors.blueGrey,
  };
}

String _normalized(String status) {
  return status.toLowerCase().replaceAll(RegExp(r'[^a-z]'), '');
}
