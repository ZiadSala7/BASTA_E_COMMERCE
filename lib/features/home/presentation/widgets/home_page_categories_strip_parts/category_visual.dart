part of '../home_page_categories_strip.dart';

class _CategoryVisual extends StatelessWidget {
  const _CategoryVisual({required this.data});

  final _CategoryData data;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      data.icon,
      color: AppColors.readable(context, data.accent),
      size: 25,
    );
    final imageUrl = data.imageUrl;

    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: data.accent.withOpacity(0.11),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: data.accent.withOpacity(0.18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl == null || imageUrl.isEmpty
          ? icon
          : Image.network(
              imageUrl,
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
