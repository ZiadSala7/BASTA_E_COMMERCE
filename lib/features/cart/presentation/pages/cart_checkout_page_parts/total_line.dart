part of '../cart_checkout_page.dart';

class _TotalLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _TotalLine({
    required this.label,
    required this.value,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.cairo(
              color: isBold
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
              fontSize: isBold ? 14.5 : 13,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: GoogleFonts.cairo(
              color: isBold
                  ? AppColors.primaryFor(context)
                  : colorScheme.onSurface,
              fontSize: isBold ? 16 : 13,
              fontWeight: isBold ? FontWeight.w900 : FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
