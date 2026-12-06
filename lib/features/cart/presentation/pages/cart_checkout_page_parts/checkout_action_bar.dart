part of '../cart_checkout_page.dart';

class _CheckoutActionBar extends StatelessWidget {
  final double total;

  /// True while shipping is not quoted yet, so [total] excludes it.
  final bool shippingPending;
  final bool isLoading;
  final bool isEnabled;
  final VoidCallback onPay;

  const _CheckoutActionBar({
    required this.total,
    required this.isLoading,
    this.shippingPending = false,
    required this.isEnabled,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 22,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shippingPending
                        ? l10n.pick(
                            ar: '${l10n.grandTotal} (بدون الشحن)',
                            en: '${l10n.grandTotal} (excl. shipping)',
                          )
                        : l10n.grandTotal,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      color: colorScheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _money(total, context),
                    style: GoogleFonts.cairo(
                      color: AppColors.primaryFor(context),
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      height: 1.1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: isLoading || !isEnabled ? null : onPay,
                icon: isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.lock_outline_rounded, size: 18),
                label: Text(
                  isLoading
                      ? l10n.pick(ar: 'جاري المعالجة...', en: 'Processing...')
                      : l10n.proceedToCheckout,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _money(double value, BuildContext context) =>
    CurrencyHelper.format(value, context: context);
