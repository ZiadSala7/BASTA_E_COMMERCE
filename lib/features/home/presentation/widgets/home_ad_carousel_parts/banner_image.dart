part of '../home_ad_carousel.dart';

class _BannerImage extends StatelessWidget {
  final HomeAdBanner banner;

  const _BannerImage({required this.banner});

  @override
  Widget build(BuildContext context) {
    if (banner.imageAsset != null && banner.imageAsset!.isNotEmpty) {
      return Image.asset(
        banner.imageAsset!,
        fit: BoxFit.fill,
        errorBuilder: (_, _, _) => const _BannerFallback(),
      );
    }

    if (banner.imageUrl.isEmpty) {
      return const _BannerFallback();
    }

    // A banner of the platform size fills the card. One of another shape
    // (e.g. a square or portrait store ad) is shown whole, on a blurred copy
    // of itself instead of empty bars.
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRect(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Image.network(
              banner.imageUrl,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        ),
        Image.network(
          banner.imageUrl,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const _BannerFallback(),
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return const _BannerFallback();
          },
        ),
      ],
    );
  }
}
