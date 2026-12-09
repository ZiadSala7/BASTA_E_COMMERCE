import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/extensions/app_localizations_x.dart';
import '../../../../core/utils/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../domain/entities/product_entity.dart';
import '../models/product_detail_args.dart';
import '../models/product_variant_options.dart';

class ProductVariantSelector extends StatelessWidget {
  final ProductDetailArgs product;
  final ProductVariantEntity? selectedVariant;
  final ValueChanged<ProductVariantEntity> onVariantSelected;

  const ProductVariantSelector({
    super.key,
    required this.product,
    required this.selectedVariant,
    required this.onVariantSelected,
  });

  /// The attribute name in the app's language when it is a common English
  /// key; names typed in Arabic (e.g. "المقاس") are shown as they are.
  static String optionLabel(String name, AppLocalizations l10n) {
    switch (name.trim().toLowerCase()) {
      case 'size':
        return l10n.variantSize;
      case 'color':
      case 'colour':
        return l10n.variantColor;
      case 'weight':
        return l10n.variantWeight;
      default:
        return name;
    }
  }

  static bool _isColorName(String name) {
    final key = name.trim().toLowerCase();
    return key == 'color' || key == 'colour' || key == 'اللون' || key == 'لون';
  }

  @override
  Widget build(BuildContext context) {
    final options = ProductVariantOptions(product.variants);
    if (!options.hasChoice) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final selection = ProductVariantOptions.selectionOf(selectedVariant);
    final singleOption = options.options.length == 1;

    final sections = <Widget>[];
    if (options.needsPlainChoice) {
      sections.add(
        _section(
          context,
          title: l10n.variantOptionsTitle,
          chips: [
            for (var i = 0; i < product.variants.length; i++)
              _chip(
                context,
                label: l10n.variantOptionNumber('${i + 1}'),
                price: product.variants[i].price,
                isSelected: product.variants[i].id == selectedVariant?.id,
                isOutOfStock: product.variants[i].isOutOfStock,
                onTap: () => onVariantSelected(product.variants[i]),
              ),
          ],
        ),
      );
    } else {
      for (final option in options.options) {
        sections.add(
          _section(
            context,
            title: optionLabel(option.name, l10n),
            selectedValue: selection[option.name],
            chips: [
              for (final value in option.values)
                _optionChip(
                  context,
                  options: options,
                  selection: selection,
                  option: option,
                  value: value,
                  showPrice: singleOption,
                ),
            ],
          ),
        );
      }
    }

    return Container(
      key: const ValueKey('product-variant-selector'),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0) const SizedBox(height: 18),
            sections[i],
          ],
        ],
      ),
    );
  }

  Widget _optionChip(
    BuildContext context, {
    required ProductVariantOptions options,
    required Map<String, String> selection,
    required VariantOption option,
    required String value,
    required bool showPrice,
  }) {
    final match = options.select(selection, option.name, value);
    final isSelected = selection[option.name] == value;
    final isOutOfStock = !options.isAvailable(selection, option.name, value);
    void onTap() {
      if (match != null) onVariantSelected(match);
    }

    final swatch = _isColorName(option.name) ? _tryParseHex(value) : null;
    if (swatch != null) {
      return _swatch(context, swatch, isSelected: isSelected, onTap: onTap);
    }
    return _chip(
      context,
      label: value,
      price: showPrice ? match?.price : null,
      isSelected: isSelected,
      isOutOfStock: isOutOfStock,
      onTap: onTap,
    );
  }

  Widget _section(
    BuildContext context, {
    required String title,
    String? selectedValue,
    required List<Widget> chips,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Text(
              title,
              style: GoogleFonts.cairo(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: colorScheme.onSurface,
              ),
            ),
            if (selectedValue != null && selectedValue.isNotEmpty)
              Text(
                selectedValue,
                style: GoogleFonts.cairo(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryFor(context),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: chips),
      ],
    );
  }

  Widget _swatch(
    BuildContext context,
    Color color, {
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected
                ? AppColors.primaryFor(context)
                : Colors.transparent,
            width: 2,
          ),
        ),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: isSelected
              ? Center(
                  child: Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: _contrastColor(color),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    double? price,
    required bool isSelected,
    required bool isOutOfStock,
    required VoidCallback onTap,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final primary = AppColors.primaryFor(context);
    return InkWell(
      onTap: isOutOfStock ? null : onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? primary.withValues(alpha: 0.14)
              : colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? primary
                : isOutOfStock
                ? colorScheme.outlineVariant.withValues(alpha: 0.35)
                : colorScheme.outlineVariant,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 13.5,
                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                color: isOutOfStock
                    ? colorScheme.onSurfaceVariant.withValues(alpha: 0.4)
                    : isSelected
                    ? primary
                    : colorScheme.onSurface,
                decoration: isOutOfStock ? TextDecoration.lineThrough : null,
              ),
            ),
            if (price != null && price > 0) ...[
              const SizedBox(height: 2),
              Text(
                l10n.formatPrice(price),
                style: GoogleFonts.cairo(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isSelected ? primary : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Color? _tryParseHex(String value) {
    var hex = value.trim();
    if (!hex.startsWith('#') && hex.length != 6 && hex.length != 8) {
      return null;
    }
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) hex = 'FF$hex';
    final intVal = int.tryParse(hex, radix: 16);
    if (intVal == null) return null;
    return Color(intVal);
  }

  Color _contrastColor(Color color) {
    // Calculate luminance
    final luminance = color.computeLuminance();
    return luminance > 0.5 ? Colors.black87 : Colors.white;
  }
}
