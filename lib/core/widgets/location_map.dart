import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../app/app_theme.dart';

/// Optional, free OpenStreetMap view built on flutter_map (no API key).
///
/// Tiles are downloaded from the internet; when offline the map simply shows
/// grey tiles — the rest of the app keeps working. The field's coordinates are
/// still stored, so the map fills in as soon as the phone is back online.
class FieldMapView extends StatelessWidget {
  final double lat;
  final double lon;
  final double height;
  final bool interactive;

  const FieldMapView({
    super.key,
    required this.lat,
    required this.lon,
    this.height = 180,
    this.interactive = true,
  });

  @override
  Widget build(BuildContext context) {
    final center = LatLng(lat, lon);
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: SizedBox(
        height: height,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: center,
            initialZoom: 14,
            interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all : InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.example.cropbook',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: center,
                  width: 44,
                  height: 44,
                  child: const Icon(
                    Icons.location_on,
                    color: AppTheme.red,
                    size: 40,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// A tappable map used while adding or editing a field. Tapping anywhere drops
/// the pin and reports the chosen coordinates through [onPick].
class FieldMapPicker extends StatefulWidget {
  final double? lat;
  final double? lon;
  final void Function(double lat, double lon) onPick;
  final double height;

  const FieldMapPicker({
    super.key,
    required this.lat,
    required this.lon,
    required this.onPick,
    this.height = 200,
  });

  @override
  State<FieldMapPicker> createState() => _FieldMapPickerState();
}

class _FieldMapPickerState extends State<FieldMapPicker> {
  // Default view: centre of Pakistan when no coordinates are chosen yet.
  static const _defaultCenter = LatLng(30.3753, 69.3451);

  late LatLng _pin;
  bool _hasPin = false;

  @override
  void initState() {
    super.initState();
    if (widget.lat != null && widget.lon != null) {
      _pin = LatLng(widget.lat!, widget.lon!);
      _hasPin = true;
    } else {
      _pin = _defaultCenter;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox(
            height: widget.height,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: _hasPin ? _pin : _defaultCenter,
                initialZoom: _hasPin ? 14 : 5.5,
                onTap: (_, latLng) {
                  setState(() {
                    _pin = latLng;
                    _hasPin = true;
                  });
                  widget.onPick(latLng.latitude, latLng.longitude);
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.cropbook',
                ),
                if (_hasPin)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _pin,
                        width: 44,
                        height: 44,
                        child: const Icon(
                          Icons.location_on,
                          color: AppTheme.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _hasPin
              ? 'Pinned at ${_pin.latitude.toStringAsFixed(4)}, '
                  '${_pin.longitude.toStringAsFixed(4)}'
              : 'Tap the map to mark your field (optional)',
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }
}
