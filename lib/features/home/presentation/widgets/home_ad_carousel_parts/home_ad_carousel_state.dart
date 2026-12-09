part of '../home_ad_carousel.dart';

/// Card height for a banner of [aspectRatio] (width / height) shown
/// [pageWidth] wide: the image's own shape, within sane phone limits.
double bannerCardHeight(double pageWidth, double aspectRatio) =>
    (pageWidth / aspectRatio).clamp(56.0, 260.0).toDouble();

class _HomeAdCarouselState extends State<HomeAdCarousel> {
  final _pageController = PageController(viewportFraction: 0.92);
  int _currentIndex = 0;
  Timer? _autoPlayTimer;

  // Width / height of the uploaded banner images. The platform uploads wide
  // strips (e.g. 3504x652) with the text inside the image, so the card takes
  // the image's own shape instead of a fixed 1.9:1 box that cropped it.
  double _aspectRatio = 1.9;
  ImageStream? _ratioStream;
  ImageStreamListener? _ratioListener;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
    _resolveAspectRatio();
  }

  void _resolveAspectRatio() {
    final url = widget.items
        .map((banner) => banner.imageUrl)
        .firstWhere((u) => u.isNotEmpty, orElse: () => '');
    _stopRatioStream();
    if (url.isEmpty) return;
    final stream = NetworkImage(url).resolve(ImageConfiguration.empty);
    final listener = ImageStreamListener((info, _) {
      final width = info.image.width, height = info.image.height;
      info.dispose();
      if (!mounted || height <= 0) return;
      setState(() => _aspectRatio = (width / height).clamp(1.0, 8.0));
    }, onError: (_, _) {});
    stream.addListener(listener);
    _ratioStream = stream;
    _ratioListener = listener;
  }

  void _stopRatioStream() {
    final listener = _ratioListener;
    if (listener != null) _ratioStream?.removeListener(listener);
    _ratioStream = null;
    _ratioListener = null;
  }

  @override
  void didUpdateWidget(covariant HomeAdCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length ||
        oldWidget.autoPlayInterval != widget.autoPlayInterval) {
      _startAutoPlay();
    }
    if (oldWidget.items.isEmpty != widget.items.isEmpty ||
        (widget.items.isNotEmpty &&
            oldWidget.items.first.imageUrl != widget.items.first.imageUrl)) {
      _resolveAspectRatio();
    }
  }

  @override
  void dispose() {
    _autoPlayTimer?.cancel();
    _stopRatioStream();
    _pageController.dispose();
    super.dispose();
  }

  void _startAutoPlay() {
    _autoPlayTimer?.cancel();
    if (widget.items.length < 2) return;

    _autoPlayTimer = Timer.periodic(widget.autoPlayInterval, (_) {
      if (!mounted || !_pageController.hasClients) return;

      final nextIndex = (_currentIndex + 1) % widget.items.length;
      _pageController.animateToPage(
        nextIndex,
        duration: const Duration(milliseconds: 360),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final pageWidth = width * _pageController.viewportFraction;
        final cardHeight = bannerCardHeight(pageWidth, _aspectRatio);

        return Column(
          children: [
            SizedBox(
              height: cardHeight,
              child: PageView.builder(
                controller: _pageController,
                itemCount: widget.items.length,
                onPageChanged: (index) {
                  setState(() => _currentIndex = index);
                },
                itemBuilder: (context, index) {
                  final banner = widget.items[index];

                  return AnimatedBuilder(
                    animation: _pageController,
                    builder: (context, child) {
                      var scale = 1.0;
                      if (_pageController.hasClients &&
                          _pageController.position.haveDimensions) {
                        final page = _pageController.page ?? _currentIndex;
                        scale = (1 - (page - index).abs() * 0.05)
                            .clamp(0.95, 1.0)
                            .toDouble();
                      }

                      return Transform.scale(scale: scale, child: child);
                    },
                    child: _AdBannerCard(
                      banner: banner,
                      onTap: widget.onBannerTap == null
                          ? null
                          : () => widget.onBannerTap!(banner),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 14),
            _AdCarouselIndicator(
              count: widget.items.length,
              activeIndex: _currentIndex,
            ),
          ],
        );
      },
    );
  }
}
