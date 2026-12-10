import 'package:flutter/material.dart';

import '../../../../core/api/dio_consumer.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/navigation/web_link_router.dart';
import '../../../../core/utils/media_url.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/extensions/app_localizations_x.dart';

/// The two offer cards under the banners, the same as on the website's home
/// page: "Product offers" and "Offer & discount stores". The admin sets their
/// images (Arabic / English) and links on the website (Admin -> Home offers);
/// until then the default cards are shown. A tap goes where it goes on the
/// website (see [WebLinkRouter]).
class HomeOffersSection extends StatefulWidget {
  const HomeOffersSection({super.key});

  @override
  State<HomeOffersSection> createState() => _HomeOffersSectionState();
}

/// One card: its images, its link, and the default card bundled in the app.
class HomeOfferSlot {
  final String id;
  final String? imageAr;
  final String? imageEn;
  final String? link;
  final String defaultAssetAr;
  final String defaultAssetEn;

  const HomeOfferSlot({
    required this.id,
    required this.defaultAssetAr,
    required this.defaultAssetEn,
    this.imageAr,
    this.imageEn,
    this.link,
  });

  /// The uploaded image for this language (the other language's if only that
  /// one was uploaded, like the website), or null for the default card.
  String? imageFor({required bool arabic}) {
    final own = arabic ? imageAr : imageEn;
    return resolveMediaUrl(own) ?? resolveMediaUrl(arabic ? imageEn : imageAr);
  }

  String defaultAsset({required bool arabic}) =>
      arabic ? defaultAssetAr : defaultAssetEn;
}

/// The website's defaults when the admin set no link (home-offers.service.ts).
const Map<String, String?> _websiteDefaultLinks = {
  'products': '/sales',
  'stores': null,
};

/// Reads GET api/settings/home-offers.
List<HomeOfferSlot> parseHomeOffers(Object? body) {
  final data = body is Map ? body['data'] : null;
  final map = data is Map ? data : const {};
  final defaults = map['defaults'] is Map ? map['defaults'] as Map : const {};

  HomeOfferSlot slot(String id) {
    final raw = map[id] is Map ? map[id] as Map : const {};
    final fallback = defaults[id] is Map ? defaults[id] as Map : const {};
    String? text(Object? v) {
      final s = v?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return HomeOfferSlot(
      id: id,
      imageAr: text(raw['imageAr']),
      imageEn: text(raw['imageEn']),
      link:
          text(raw['link']) ??
          (fallback.containsKey('link')
              ? text(fallback['link'])
              : _websiteDefaultLinks[id]),
      defaultAssetAr: 'assets/images/offers/${id}_ar.webp',
      defaultAssetEn: 'assets/images/offers/${id}_en.webp',
    );
  }

  return [slot('products'), slot('stores')];
}

/// The cards before the settings load (or when they cannot be loaded).
final List<HomeOfferSlot> _defaultSlots = parseHomeOffers(const {});

class _HomeOffersSectionState extends State<HomeOffersSection> {
  List<HomeOfferSlot> _slots = _defaultSlots;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final response = await sl<DioConsumer>().get(Endpoints.homeOffers);
      if (!mounted) return;
      setState(() => _slots = parseHomeOffers(response.data));
    } catch (_) {
      // Keep the default cards.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final arabic = l10n?.isArabic ?? true;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          for (var i = 0; i < _slots.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _OfferCard(
              slot: _slots[i],
              arabic: arabic,
              label:
                  l10n?.pick(
                    ar: _slots[i].id == 'products'
                        ? 'عروض المنتجات'
                        : 'متاجر العروض والخصومات',
                    en: _slots[i].id == 'products'
                        ? 'Product offers'
                        : 'Offer & discount stores',
                  ) ??
                  '',
            ),
          ],
        ],
      ),
    );
  }
}

class _OfferCard extends StatelessWidget {
  final HomeOfferSlot slot;
  final bool arabic;
  final String label;

  const _OfferCard({
    required this.slot,
    required this.arabic,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final asset = slot.defaultAsset(arabic: arabic);
    final url = slot.imageFor(arabic: arabic);
    final fallback = Image.asset(asset, fit: BoxFit.cover);
    final image = url == null
        ? fallback
        : Image.network(
            url,
            fit: BoxFit.cover,
            // The default card while the uploaded one loads or if it fails.
            loadingBuilder: (context, child, progress) =>
                progress == null ? child : fallback,
            errorBuilder: (context, error, stack) => fallback,
          );
    final link = slot.link;

    return Semantics(
      button: link != null,
      label: label,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: link == null
                ? null
                : () => WebLinkRouter.open(link, context: context),
            // The website card's shape (1254 x 318), so its text is never cut.
            child: AspectRatio(aspectRatio: 1254 / 318, child: image),
          ),
        ),
      ),
    );
  }
}
