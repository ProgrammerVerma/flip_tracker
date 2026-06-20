import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../database/database_helper.dart';
import '../models/pickup_location.dart';
import '../models/item.dart';

class PickupMapScreen extends StatefulWidget {
  const PickupMapScreen({super.key});

  @override
  State<PickupMapScreen> createState() => _PickupMapScreenState();
}

class _PickupMapScreenState extends State<PickupMapScreen> {
  // Default: Waterloo, ON
  static const LatLng _defaultLocation = LatLng(43.4643, -80.5204);

  Set<Marker> _markers = {};
  LatLng _initialPosition = _defaultLocation;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  Future<void> _loadLocations() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;

    // Try to get user's current position for initial camera
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm != LocationPermission.denied &&
          perm != LocationPermission.deniedForever) {
        final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.medium,
        );
        _initialPosition = LatLng(pos.latitude, pos.longitude);
      }
    } catch (_) {
      // Fall back to default
    }

    final locations = await db.getAllPickupLocations();
    final Set<Marker> markers = {};

    for (PickupLocation loc in locations) {
      // Get the associated item for the info window
      final Item? item = await db.getItemById(loc.itemId);
      final String title = item?.name ?? loc.label;
      final String snippet = item != null
          ? 'Bought for \$${item.buyPrice.toStringAsFixed(2)}'
          : loc.label;

      markers.add(
        Marker(
          markerId: MarkerId('loc_${loc.id}'),
          position: LatLng(loc.lat, loc.lng),
          infoWindow: InfoWindow(
            title: title,
            snippet: snippet,
          ),
        ),
      );
    }

    setState(() {
      _markers = markers;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pickup Locations'),
        backgroundColor: const Color(0xFF1E88E5),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _markers.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.map, size: 80, color: Colors.grey[300]),
                      const SizedBox(height: 12),
                      const Text(
                        'No pickup locations yet.',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Capture a location when adding an item.',
                        style: TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                    ],
                  ),
                )
              : GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: _initialPosition,
                    zoom: 12,
                  ),
                  markers: _markers,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                ),
    );
  }
}
