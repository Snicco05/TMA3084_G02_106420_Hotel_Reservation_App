import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:free_map/free_map.dart';
import 'package:geolocator/geolocator.dart';
import 'hotel.dart';

class HotelMapScreen extends StatefulWidget {
  final FirebaseFirestore? firestore;

  const HotelMapScreen({super.key, this.firestore});

  @override
  State<HotelMapScreen> createState() => _HotelMapScreenState();
}

class _HotelMapScreenState extends State<HotelMapScreen> {
  static const LatLng _fcsitUnimas = LatLng(1.46829, 110.42905);

  FirebaseFirestore get _firestore =>
      widget.firestore ?? FirebaseFirestore.instance;

  final MapController _mapController = MapController();
  double _currentZoom = 14.0;
  List<Hotel> _hotels = [];
  LatLng? _userLocation;
  String? _statusMessage;
  bool _isError = false;
  bool _isLoadingLocation = false;

  String get _mapTilerUrl {
    final apiKey = dotenv.isInitialized
        ? (dotenv.env['MAPTILER_API_KEY'] ?? '')
        : '';
    return 'https://api.maptiler.com/maps/openstreetmap/256/{z}/{x}/{y}.jpg?key=$apiKey';
  }

  @override
  void initState() {
    super.initState();
    _loadHotels();
  }

  Future<void> _loadHotels() async {
    try {
      final snapshot = await _firestore.collection('hotels').get();
      if (!mounted) return;
      setState(() {
        _hotels = snapshot.docs
            .map((doc) => Hotel.fromFirestore(doc.id, doc.data()))
            .toList();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Failed to load hotels from Firestore: $e';
        _isError = true;
      });
    }
  }

  Future<void> _locateMeAndFindNearest() async {
    setState(() {
      _isLoadingLocation = true;
      _statusMessage = null;
      _isError = false;
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _statusMessage = 'Location services are disabled. Please enable GPS.';
          _isError = true;
          _isLoadingLocation = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          if (!mounted) return;
          setState(() {
            _statusMessage =
                'Location permission denied. Location access is off. Allow location access to find the nearest hotel.';
            _isError = true;
            _isLoadingLocation = false;
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _statusMessage =
              'Location permission permanently denied. Location access is off. Enable it in device settings to find the nearest hotel.';
          _isError = true;
          _isLoadingLocation = false;
        });
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      final userLatLng = LatLng(position.latitude, position.longitude);
      _mapController.move(userLatLng, 14.0);

      String nearestText = 'No hotels found in Firestore.';
      if (_hotels.isNotEmpty) {
        Hotel? nearestHotel;
        double minDistanceMeters = double.infinity;

        for (final hotel in _hotels) {
          final distance = Geolocator.distanceBetween(
            position.latitude,
            position.longitude,
            hotel.latitude,
            hotel.longitude,
          );
          if (distance < minDistanceMeters) {
            minDistanceMeters = distance;
            nearestHotel = hotel;
          }
        }

        if (nearestHotel != null) {
          final distanceKm = (minDistanceMeters / 1000).toStringAsFixed(2);
          nearestText =
              'Nearest hotel: ${nearestHotel.name} ($distanceKm km away)';
        }
      }

      if (!mounted) return;
      setState(() {
        _userLocation = userLatLng;
        _currentZoom = 14.0;
        _statusMessage = nearestText;
        _isError = false;
        _isLoadingLocation = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _statusMessage = 'Error getting location: $e';
        _isError = true;
        _isLoadingLocation = false;
      });
    }
  }

  void _zoomIn() {
    setState(() {
      _currentZoom = (_currentZoom + 1).clamp(3.0, 18.0);
    });
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  void _zoomOut() {
    setState(() {
      _currentZoom = (_currentZoom - 1).clamp(3.0, 18.0);
    });
    _mapController.move(_mapController.camera.center, _currentZoom);
  }

  void _resetToFcsit() {
    setState(() {
      _currentZoom = 15.0;
    });
    _mapController.move(_fcsitUnimas, _currentZoom);
  }

  @override
  Widget build(BuildContext context) {
    final markers = <Marker>[
      Marker(
        point: _fcsitUnimas,
        width: 110,
        height: 60,
        child: const Column(
          children: [
            Icon(Icons.school, color: Colors.blue, size: 30),
            Text(
              'FCSIT UNIMAS',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
      ..._hotels.map(
        (hotel) => Marker(
          point: LatLng(hotel.latitude, hotel.longitude),
          width: 140,
          height: 65,
          child: Column(
            children: [
              const Icon(Icons.hotel, color: Colors.red, size: 32),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                color: Colors.white.withValues(alpha: 0.85),
                child: Text(
                  hotel.name,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (_userLocation != null)
        Marker(
          point: _userLocation!,
          width: 90,
          height: 60,
          child: const Column(
            children: [
              Icon(Icons.my_location, color: Colors.green, size: 30),
              Text(
                'You',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resort Locations Map'),
        actions: [
          IconButton(
            icon: const Icon(Icons.school_outlined),
            tooltip: 'Center on FCSIT, UNIMAS',
            onPressed: _resetToFcsit,
          ),
        ],
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _fcsitUnimas,
              initialZoom: _currentZoom,
            ),
            children: [
              TileLayer(
                urlTemplate: _mapTilerUrl,
                userAgentPackageName: 'com.example.hotel_reservation_app',
              ),
              MarkerLayer(markers: markers),
            ],
          ),
          if (_statusMessage != null)
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: IgnorePointer(
                child: Material(
                  elevation: 4,
                  borderRadius: BorderRadius.circular(10),
                  color: _isError ? Colors.red.shade50 : Colors.green.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          _isError
                              ? Icons.error_outline
                              : Icons.check_circle_outline,
                          color: _isError ? Colors.red : Colors.green.shade800,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _statusMessage!,
                            style: TextStyle(
                              color: _isError
                                  ? Colors.red.shade900
                                  : Colors.green.shade900,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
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
            heroTag: 'zoom_in',
            tooltip: 'Zoom in',
            onPressed: _zoomIn,
            child: const Icon(Icons.add),
          ),
          const SizedBox(height: 8),
          FloatingActionButton.small(
            heroTag: 'zoom_out',
            tooltip: 'Zoom out',
            onPressed: _zoomOut,
            child: const Icon(Icons.remove),
          ),
          const SizedBox(height: 12),
          FloatingActionButton.extended(
            heroTag: 'locate_me',
            tooltip: 'Locate me and find nearest hotel',
            onPressed: _isLoadingLocation ? null : _locateMeAndFindNearest,
            icon: _isLoadingLocation
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: const Text('Locate Me'),
          ),
        ],
      ),
    );
  }
}