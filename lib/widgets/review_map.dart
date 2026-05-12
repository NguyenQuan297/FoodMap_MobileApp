import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;

import '../app_theme.dart';
import '../models/review_model.dart';
import 'review_tile.dart';

class ReviewMap extends StatefulWidget {
  final List<ReviewModel> reviews;
  final void Function(ReviewModel review)? onMarkerEdit;

  const ReviewMap({
    super.key,
    required this.reviews,
    this.onMarkerEdit,
  });

  @override
  State<ReviewMap> createState() => _ReviewMapState();
}

class _ReviewMapState extends State<ReviewMap> {
  static const LatLng _vietnamCenter = LatLng(16.0, 107.5);
  static const double _vietnamZoom = 5.5;

  final MapController _controller = MapController();

  List<ReviewModel> get _pinned =>
      widget.reviews.where((ReviewModel r) => r.hasLocation).toList();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fitToMarkers());
  }

  @override
  void didUpdateWidget(covariant ReviewMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reviews.length != widget.reviews.length) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitToMarkers());
    }
  }

  void _fitToMarkers() {
    if (!mounted) return;
    final List<ReviewModel> pinned = _pinned;
    if (pinned.isEmpty) return;
    if (pinned.length == 1) {
      _controller.move(
        LatLng(pinned.first.latitude!, pinned.first.longitude!),
        14,
      );
      return;
    }
    final List<LatLng> points = pinned
        .map((ReviewModel r) => LatLng(r.latitude!, r.longitude!))
        .toList();
    final LatLngBounds bounds = LatLngBounds.fromPoints(points);
    _controller.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.all(48),
      ),
    );
  }

  void _showMarkerSheet(ReviewModel review) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ReviewTile(review: review),
                if (review.address.isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.location_on,
                          size: 14,
                          color: AppTheme.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            review.address,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close),
                          label: const Text('Close'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            widget.onMarkerEdit?.call(review);
                          },
                          icon: const Icon(Icons.edit),
                          label: const Text('Edit'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<ReviewModel> pinned = _pinned;
    final int totalWithoutPin = widget.reviews.length - pinned.length;

    return Stack(
      children: <Widget>[
        FlutterMap(
          mapController: _controller,
          options: const MapOptions(
            initialCenter: _vietnamCenter,
            initialZoom: _vietnamZoom,
            minZoom: 3,
            maxZoom: 19,
          ),
          children: <Widget>[
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.foodmap.foodmap_app',
              maxNativeZoom: 19,
            ),
            MarkerLayer(
              markers: pinned.map((ReviewModel r) {
                final AppCategory cat = AppTheme.categoryByKey(r.category);
                return Marker(
                  point: LatLng(r.latitude!, r.longitude!),
                  width: 44,
                  height: 52,
                  alignment: Alignment.topCenter,
                  child: GestureDetector(
                    onTap: () => _showMarkerSheet(r),
                    child: _MarkerPin(category: cat, rating: r.rating),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              _pinnedBadge(pinned.length),
              if (totalWithoutPin > 0) _missingBadge(totalWithoutPin),
            ],
          ),
        ),
        Positioned(
          right: 12,
          bottom: 64,
          child: Column(
            children: <Widget>[
              _zoomButton(Icons.add, () {
                _controller.move(
                  _controller.camera.center,
                  _controller.camera.zoom + 1,
                );
              }),
              const SizedBox(height: 6),
              _zoomButton(Icons.remove, () {
                _controller.move(
                  _controller.camera.center,
                  _controller.camera.zoom - 1,
                );
              }),
              const SizedBox(height: 6),
              if (pinned.isNotEmpty)
                _zoomButton(Icons.center_focus_strong, _fitToMarkers),
            ],
          ),
        ),
        if (pinned.isEmpty) _emptyOverlay(totalWithoutPin),
        _attribution(),
      ],
    );
  }

  Widget _zoomButton(IconData icon, VoidCallback onTap) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(icon, color: AppTheme.primary, size: 22),
        ),
      ),
    );
  }

  Widget _pinnedBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.primary,
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.place, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            '$count ${count == 1 ? 'pin' : 'pins'}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _missingBadge(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.location_off,
            size: 14,
            color: AppTheme.textSecondary,
          ),
          const SizedBox(width: 4),
          Text(
            '$count without location',
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyOverlay(int total) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 32),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(14),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 12,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.map_outlined,
              size: 40,
              color: AppTheme.primary,
            ),
            const SizedBox(height: 8),
            Text(
              total == 0 ? 'No reviews yet' : 'No reviews with location',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Add an address to your reviews and they will appear here as pins.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _attribution() {
    return Positioned(
      right: 4,
      top: 4,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          '© OpenStreetMap',
          style: TextStyle(fontSize: 10, color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}

class _MarkerPin extends StatelessWidget {
  final AppCategory category;
  final int rating;

  const _MarkerPin({required this.category, required this.rating});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: category.color,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 2.5),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Icon(category.icon, color: Colors.white, size: 20),
        ),
        CustomPaint(
          size: const Size(12, 8),
          painter: _PinTailPainter(color: category.color),
        ),
      ],
    );
  }
}

class _PinTailPainter extends CustomPainter {
  final Color color;
  _PinTailPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color;
    final Path path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
