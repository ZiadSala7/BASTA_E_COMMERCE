part of '../stores_listing_page.dart';

class _StoreIcon extends StatelessWidget {
  const _StoreIcon({this.logoUrl});

  final String? logoUrl;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final icon = Icon(
      Icons.storefront_outlined,
      color: colorScheme.primary,
      size: 26,
    );
    final url = logoUrl;

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: colorScheme.primary.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: url == null || url.isEmpty
          ? icon
          : Image.network(
              url,
              fit: BoxFit.cover,
              width: 48,
              height: 48,
              errorBuilder: (_, _, _) => icon,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return icon;
              },
            ),
    );
  }
}
