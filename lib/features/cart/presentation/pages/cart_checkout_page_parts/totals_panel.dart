part of '../cart_checkout_page.dart';

class _TotalsPanel extends StatelessWidget {
  final double subtotal;

  /// Null until shipping is quoted for the chosen address.
  final double? shipping;
  final bool shippingUnavailable;
  final String? couponCode;
  final double discount;
  final double total;

  const _TotalsPanel({
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.total,
    this.shippingUnavailable = false,
    this.couponCode,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final shipping = this.shipping;
    final code = couponCode;

    return _Panel(
      title: l10n.pick(ar: 'ملخص الدفع', en: 'Payment summary'),
      child: Column(
        children: [
          _TotalLine(label: l10n.subtotal, value: _money(subtotal, context)),
          const SizedBox(height: 8),
          _TotalLine(
            label: l10n.pick(ar: 'الشحن', en: 'Shipping'),
            value: shipping != null
                ? _money(shipping, context)
                : shippingUnavailable
                ? l10n.pick(ar: 'غير متاح', en: 'Unavailable')
                : l10n.pick(
                    ar: 'يُحسب بعد اختيار العنوان',
                    en: 'Calculated after choosing the address',
                  ),
          ),
          if (code != null || discount > 0) ...[
            const SizedBox(height: 8),
            _TotalLine(
              label: code != null
                  ? l10n.pick(ar: 'خصم الكوبون ($code)', en: 'Coupon ($code)')
                  : l10n.pick(ar: 'خصم الكوبون', en: 'Coupon discount'),
              value: discount > 0
                  ? '-${_money(discount, context)}'
                  : l10n.pick(
                      ar: 'يُطبّق عند الدفع',
                      en: 'Applied at checkout',
                    ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          _TotalLine(
            label: l10n.grandTotal,
            value: _money(total, context),
            isBold: true,
          ),
          if (shipping == null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.pick(
                  ar: 'المجموع لا يشمل الشحن بعد.',
                  en: 'Total does not include shipping yet.',
                ),
                style: GoogleFonts.cairo(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
