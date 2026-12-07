part of '../cart_page.dart';

class _BackendCouponCard extends StatelessWidget {
  const _BackendCouponCard({
    required this.controller,
    required this.hasDiscount,
    required this.isLoading,
    required this.onApply,
    this.appliedCode,
    this.onRemove,
    this.notice,
  });

  final TextEditingController controller;
  final bool hasDiscount;
  final bool isLoading;
  final VoidCallback onApply;

  /// Coupon currently in effect on the cart (applied here or on the server).
  final String? appliedCode;

  /// Removes [appliedCode] from the cart.
  final VoidCallback? onRemove;

  /// Why the coupon saved on the cart no longer applies.
  final String? notice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final code = appliedCode;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: hasDiscount
              ? AppColors.accentGreen.withOpacity(0.35)
              : colorScheme.outlineVariant.withOpacity(0.7),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hasDiscount
                      ? AppColors.accentGreen.withOpacity(0.12)
                      : AppColors.accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  hasDiscount
                      ? Icons.check_circle_outline_rounded
                      : Icons.local_offer_outlined,
                  color: hasDiscount ? AppColors.accentGreen : AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: controller,
                  style: GoogleFonts.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    hintText: l10n.coupon,
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withOpacity(
                      0.35,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.primaryFor(context),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: isLoading ? null : onApply,
                  child: isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(l10n.applyCoupon),
                ),
              ),
            ],
          ),
          if (code != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: AppColors.accentGreen,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.pick(
                      ar: 'كوبون مطبّق: $code',
                      en: 'Coupon applied: $code',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      color: AppColors.accentGreen,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (onRemove != null)
                  IconButton(
                    key: const ValueKey('remove-coupon'),
                    onPressed: isLoading ? null : onRemove,
                    tooltip: l10n.pick(
                      ar: 'إزالة الكوبون',
                      en: 'Remove coupon',
                    ),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
          ],
          if (code == null && notice != null) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: Color(0xFFF59E0B),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.pick(
                      ar: 'لم يعد الكوبون المحفوظ صالحاً: $notice',
                      en: 'The saved coupon no longer applies: $notice',
                    ),
                    style: GoogleFonts.cairo(
                      color: const Color(0xFFB45309),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
