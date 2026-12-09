part of '../cart_page.dart';

class _CartCheckoutSummary extends StatelessWidget {
  const _CartCheckoutSummary({
    required this.subtotal,
    required this.shipping,
    required this.discount,
    required this.onCheckout,
    this.couponCode,
  });

  final double subtotal;
  final double shipping;
  final double discount;
  final VoidCallback onCheckout;

  /// Coupon in effect, if any. Shown even when its discount is not known
  /// yet (the server then applies it at checkout).
  final String? couponCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final total = subtotal + shipping - discount;
    final code = couponCode;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 28,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(height: 12),
            _SummaryRow(
              label: l10n.pick(ar: 'المجموع الفرعي', en: 'Subtotal'),
              value: _money(subtotal, context),
            ),
            // APP-17: the total includes shipping, so show it.
            if (shipping > 0) ...[
              const SizedBox(height: 6),
              _SummaryRow(
                label: l10n.pick(ar: 'الشحن', en: 'Shipping'),
                value: _money(shipping, context),
              ),
            ],
            if (code != null || discount > 0) ...[
              const SizedBox(height: 6),
              // Same wording as the checkout page's totals panel.
              _SummaryRow(
                label: code != null
                    ? l10n.pick(ar: 'خصم الكوبون ($code)', en: 'Coupon ($code)')
                    : l10n.pick(ar: 'خصم الكوبون', en: 'Coupon discount'),
                value: discount > 0
                    ? '-${_money(discount, context)}'
                    : l10n.pick(
                        ar: 'يُطبّق عند الدفع',
                        en: 'Applied at checkout',
                      ),
                valueColor: AppColors.accentGreen,
              ),
            ],
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.pick(ar: 'الإجمالي', en: 'Total'),
                        style: GoogleFonts.cairo(
                          color: colorScheme.onSurfaceVariant,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _money(total, context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          color: AppColors.onDarkAccent(context),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: onCheckout,
                    icon: const Icon(Icons.lock_outline_rounded, size: 18),
                    label: Text(
                      l10n.proceedToCheckout,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
