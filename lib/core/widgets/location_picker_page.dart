import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart';

import '../extensions/app_localizations_x.dart';
import '../utils/app_colors.dart';
import '../utils/location_diagnostics.dart';
import '../utils/open_street_map_attribution.dart';
import '../../l10n/app_localizations.dart';

class LocationPickerPage extends StatefulWidget {
  static const String routePath = '/checkout/location-picker';

  /// Amman, used when the page is opened without explicit arguments.
  static const LatLng defaultCenter = LatLng(31.9539, 35.9106);

  const LocationPickerPage({
    super.key,
    required this.initialCenter,
    this.selectedLocation,
    this.title,
  });

  final LatLng initialCenter;
  final LatLng? selectedLocation;
  final String? title;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class LocationPickerArgs {
  const LocationPickerArgs({
    required this.initialCenter,
    this.selectedLocation,
  });

  final LatLng initialCenter;
  final LatLng? selectedLocation;
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  final MapController _controller = MapController();
  late LatLng _currentCenter;
  LatLng? _selected;
  String _selectionSource = 'initial_center';

  @override
  void initState() {
    super.initState();
    _currentCenter = widget.selectedLocation ?? widget.initialCenter;
    _selected = widget.selectedLocation;
    _selectionSource = widget.selectedLocation == null
        ? 'initial_center'
        : 'existing_selection';
    LocationDiagnostics.log('Picker opened', {
      'hasSelectedLocation': widget.selectedLocation != null,
    });
  }

  void _confirm() {
    final location = _selected ?? _currentCenter;
    LocationDiagnostics.log('Confirm pressed', {
      'selectionSource': _selectionSource,
      'hasExplicitPin': _selected != null,
    });
    Navigator.of(context).pop<LatLng>(location);
  }

  void _moveToSelection() {
    LocationDiagnostics.log('Center-on-selection pressed', {
      'hasExplicitPin': _selected != null,
    });
    _controller.move(_selected ?? _currentCenter, 15);
  }

  Future<void> _useCurrentLocation() async {
    final l10n = AppLocalizations.of(context)!;
    LocationDiagnostics.log('Current-location request started');
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        LocationDiagnostics.log('Current-location request blocked', {
          'reason': 'location_service_disabled',
        });
        _showLocationMessage(
          l10n.pick(
            ar: 'فعّل خدمة الموقع على جهازك ثم حاول مرة أخرى.',
            en: 'Enable location services on your device and try again.',
          ),
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      LocationDiagnostics.log('Location permission checked', {
        'permission': permission.name,
      });
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationMessage(
          l10n.pick(
            ar: 'اسمح للتطبيق بالوصول إلى موقعك لاستخدام موقعك الحالي.',
            en: 'Allow location access to use your current location.',
          ),
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final location = LatLng(position.latitude, position.longitude);
      setState(() {
        _currentCenter = location;
        _selected = location;
        _selectionSource = 'current_location';
      });
      _controller.move(location, 15);
      LocationDiagnostics.log('Current-location request succeeded', {
        'accuracyMeters': position.accuracy,
      });
    } on LocationServiceDisabledException catch (error, stackTrace) {
      LocationDiagnostics.logError(
        'Current-location request failed: service disabled',
        error,
        stackTrace,
      );
      _showLocationMessage(
        l10n.pick(
          ar: 'فعّل خدمة الموقع على جهازك ثم حاول مرة أخرى.',
          en: 'Enable location services on your device and try again.',
        ),
      );
    } on PermissionDeniedException catch (error, stackTrace) {
      LocationDiagnostics.logError(
        'Current-location request failed: permission denied',
        error,
        stackTrace,
      );
      _showLocationMessage(
        l10n.pick(
          ar: 'اسمح للتطبيق بالوصول إلى موقعك لاستخدام موقعك الحالي.',
          en: 'Allow location access to use your current location.',
        ),
      );
    } on TimeoutException catch (error, stackTrace) {
      LocationDiagnostics.logError(
        'Current-location request timed out',
        error,
        stackTrace,
      );
      _showLocationMessage(l10n.currentLocationError);
    } on PlatformException catch (error, stackTrace) {
      LocationDiagnostics.logError(
        'Current-location platform error',
        error,
        stackTrace,
      );
      _showLocationMessage(l10n.currentLocationError);
    } catch (error, stackTrace) {
      LocationDiagnostics.logError(
        'Unexpected current-location error',
        error,
        stackTrace,
      );
      _showLocationMessage(l10n.currentLocationError);
    }
  }

  void _showLocationMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? l10n.pick(ar: 'حدد الموقع', en: 'Choose location'),
        ),
        actions: [
          TextButton.icon(
            onPressed: _confirm,
            icon: const Icon(Icons.check_rounded, color: Colors.white),
            label: Text(
              l10n.pick(ar: 'تأكيد', en: 'Confirm'),
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: _currentCenter,
              initialZoom: 15,
              minZoom: 3,
              maxZoom: 19,
              onMapReady: () =>
                  LocationDiagnostics.log('Map is ready for selection'),
              onTap: (_, point) {
                setState(() {
                  _selected = point;
                  _selectionSource = 'map_tap';
                });
                LocationDiagnostics.log('Map tapped; pin selected');
              },
              onPositionChanged: (camera, hasGesture) {
                _currentCenter = camera.center;
                if (hasGesture) {
                  final clearedPin = _selected != null;
                  if (clearedPin) {
                    setState(() => _selected = null);
                  }
                  _selectionSource = 'map_center_after_gesture';
                  if (clearedPin) {
                    LocationDiagnostics.log(
                      'Map gesture moved selection from pin to map center',
                    );
                  }
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'busta',
              ),
              if (_selected case final selected?)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selected,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_pin,
                        color: Color(0xFFE53935),
                        size: 40,
                      ),
                    ),
                  ],
                ),
              RichAttributionWidget(
                attributions: [
                  TextSourceAttribution(
                    '© OpenStreetMap contributors',
                    onTap: () =>
                        OpenStreetMapAttribution.openCopyrightPage(context),
                  ),
                ],
              ),
            ],
          ),
          IgnorePointer(
            child: Icon(
              Icons.add_location_alt_rounded,
              color: AppColors.onDarkAccent(context).withValues(alpha: 0.9),
              size: 36,
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 18 + MediaQuery.paddingOf(context).bottom,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Icon(
                      Icons.touch_app_rounded,
                      color: AppColors.onDarkAccent(context),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l10n.pick(
                          ar: 'اضغط على المكان أو حرك الخريطة ثم أكد الموقع.',
                          en: 'Tap a point or move the map, then confirm.',
                        ),
                        style: GoogleFonts.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: _confirm,
                      child: Text(l10n.pick(ar: 'استخدام', en: 'Use')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'location-picker-return-to-pin',
            onPressed: _moveToSelection,
            tooltip: l10n.pick(ar: 'العودة للموقع المحدد', en: 'Return to pin'),
            child: const Icon(Icons.center_focus_strong_rounded),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'location-picker-current-location',
            onPressed: _useCurrentLocation,
            tooltip: l10n.pick(
              ar: 'استخدام موقعي الحالي',
              en: 'Use my current location',
            ),
            child: const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
    );
  }
}
