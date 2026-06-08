import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/foundation.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  bool _isSharingLocation = false;
  String _selectedDuration = '10 Minutes';
  Timer? _sharingTimer;
  Duration _remainingTime = Duration.zero;
  bool _showDurationModal = false;
  bool _showStopConfirmation = false;
  
  // Map controller
  final Completer<GoogleMapController> _mapController = Completer<GoogleMapController>();
  CameraPosition? _initialCameraPosition;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  Position? _currentPosition;
  StreamSubscription<Position>? _positionStreamSubscription;
  bool _isLoadingLocation = true;
  bool _mapError = false;
  String _errorMessage = '';
  
  // Nearby services
  bool _showNearbyPolice = false;
  bool _showNearbyHospitals = false;
  bool _showNearbyFireStations = false;
  LatLng? _selectedDestination;
  bool _showDirections = false;

  // Nearby locations data with coordinates
  final List<Map<String, dynamic>> _nearbyPolice = [
    {'name': 'Banjara Hills Police Station', 'address': 'Road No. 12, Banjara Hills', 'phone': '100', 'lat': 17.4326, 'lng': 78.4071},
    {'name': 'Jubilee Hills Police Station', 'address': 'Jubilee Hills Checkpost', 'phone': '100', 'lat': 17.4416, 'lng': 78.3962},
    {'name': 'Madhapur Police Station', 'address': 'Madhapur Main Road', 'phone': '100', 'lat': 17.4485, 'lng': 78.3915},
  ];

  final List<Map<String, dynamic>> _nearbyHospitals = [
    {'name': 'Apollo Hospital', 'address': 'Jubilee Hills, Hyderabad', 'phone': '108', 'lat': 17.4389, 'lng': 78.3905},
    {'name': 'Care Hospital', 'address': 'Banjara Hills, Hyderabad', 'phone': '108', 'lat': 17.4356, 'lng': 78.4023},
    {'name': 'Yashoda Hospital', 'address': 'Somajiguda, Hyderabad', 'phone': '108', 'lat': 17.4452, 'lng': 78.3878},
  ];

  final List<Map<String, dynamic>> _nearbyFireStations = [
    {'name': 'Fire Station - Banjara Hills', 'address': 'Road No. 10, Banjara Hills', 'phone': '101', 'lat': 17.4301, 'lng': 78.4089},
    {'name': 'Fire Station - Jubilee Hills', 'address': 'Jubilee Hills', 'phone': '101', 'lat': 17.4423, 'lng': 78.3945},
    {'name': 'Fire Station - Madhapur', 'address': 'HITEC City, Madhapur', 'phone': '101', 'lat': 17.4498, 'lng': 78.3890},
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _sharingTimer?.cancel();
    _positionStreamSubscription?.cancel();
    super.dispose();
  }

  // Calculate distance between two coordinates in meters
  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371000; // Earth's radius in meters
    final double dLat = _toRadians(lat2 - lat1);
    final double dLng = _toRadians(lng2 - lng1);
    
    final double a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_toRadians(lat1)) * math.cos(_toRadians(lat2)) *
        math.sin(dLng / 2) * math.sin(dLng / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    
    return earthRadius * c;
  }

  double _toRadians(double degree) {
    return degree * math.pi / 180;
  }

  // Format distance for display
  String _formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)} km';
    }
  }

  // Sort nearby locations by distance from current location
  List<Map<String, dynamic>> _sortNearbyLocations(List<Map<String, dynamic>> locations) {
    if (_currentPosition == null) return locations;
    
    final sortedLocations = List<Map<String, dynamic>>.from(locations);
    sortedLocations.sort((a, b) {
      final distanceA = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        a['lat'],
        a['lng'],
      );
      final distanceB = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        b['lat'],
        b['lng'],
      );
      return distanceA.compareTo(distanceB);
    });
    
    // Add calculated distance to each location
    for (var location in sortedLocations) {
      final distance = _calculateDistance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        location['lat'],
        location['lng'],
      );
      location['distance'] = _formatDistance(distance);
      location['distanceInMeters'] = distance;
    }
    
    return sortedLocations;
  }

  Future<void> _getCurrentLocation() async {
    try {
      debugPrint('📍 Getting current location...');
      
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('❌ Location services are disabled');
        setState(() {
          _isLoadingLocation = false;
          _mapError = true;
          _errorMessage = 'Location services are disabled. Please enable them in settings.';
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        debugPrint('🔐 Requesting location permission...');
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('❌ Location permission denied');
          setState(() {
            _isLoadingLocation = false;
            _mapError = true;
            _errorMessage = 'Location permission denied. Please grant permission in settings.';
          });
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('❌ Location permission permanently denied');
        setState(() {
          _isLoadingLocation = false;
          _mapError = true;
          _errorMessage = 'Location permission permanently denied. Please enable it in app settings.';
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      
      debugPrint('✅ Current location: ${position.latitude}, ${position.longitude}');
      
      setState(() {
        _currentPosition = position;
        _isLoadingLocation = false;
        _initialCameraPosition = CameraPosition(
          target: LatLng(position.latitude, position.longitude),
          zoom: 16,
        );
        _markers = {
          Marker(
            markerId: const MarkerId('current_location'),
            position: LatLng(position.latitude, position.longitude),
            infoWindow: const InfoWindow(title: 'Your Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          ),
        };
      });

      // Start listening to location updates
      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((Position position) {
        debugPrint('🔄 Location updated: ${position.latitude}, ${position.longitude}');
        setState(() {
          _currentPosition = position;
          _markers = {
            Marker(
              markerId: const MarkerId('current_location'),
              position: LatLng(position.latitude, position.longitude),
              infoWindow: const InfoWindow(title: 'Your Location'),
              icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
            ),
          };
        });
        
        // Move camera to new location
        _mapController.future.then((controller) {
          controller.animateCamera(
            CameraUpdate.newLatLng(
              LatLng(position.latitude, position.longitude),
            ),
          );
        });
      });
    } catch (e) {
      debugPrint('❌ Error getting location: $e');
      setState(() {
        _isLoadingLocation = false;
        _mapError = true;
        _errorMessage = 'Error getting location: ${e.toString()}';
      });
    }
  }

  Future<void> _showRouteToDestination(LatLng destination) async {
    if (_currentPosition == null) {
      debugPrint('❌ Cannot show route: current location is null');
      return;
    }

    debugPrint('🧭 Showing route to destination: ${destination.latitude}, ${destination.longitude}');
    
    final distance = _calculateDistance(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
      destination.latitude,
      destination.longitude,
    );
    debugPrint('📏 Distance to destination: ${_formatDistance(distance)}');

    setState(() {
      _selectedDestination = destination;
      _showDirections = true;
      
      // Add destination marker
      _markers = {
        Marker(
          markerId: const MarkerId('current_location'),
          position: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
          infoWindow: const InfoWindow(title: 'Your Location'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
        Marker(
          markerId: const MarkerId('destination'),
          position: destination,
          infoWindow: const InfoWindow(title: 'Destination'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      };

      // Add polyline (simulated route - in production, use Google Directions API)
      _polylines = {
        Polyline(
          polylineId: const PolylineId('route'),
          points: [
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            destination,
          ],
          color: const Color(0xFF0A2463),
          width: 5,
        ),
      };
    });

    // Fit camera to show both markers
    _mapController.future.then((controller) {
      LatLngBounds bounds = LatLngBounds(
        southwest: LatLng(
          _currentPosition!.latitude < destination.latitude
              ? _currentPosition!.latitude
              : destination.latitude,
          _currentPosition!.longitude < destination.longitude
              ? _currentPosition!.longitude
              : destination.longitude,
        ),
        northeast: LatLng(
          _currentPosition!.latitude > destination.latitude
              ? _currentPosition!.latitude
              : destination.latitude,
          _currentPosition!.longitude > destination.longitude
              ? _currentPosition!.longitude
              : destination.longitude,
        ),
      );
      controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
      debugPrint('🗺️ Camera fitted to show route');
    });

    // Close modals
    setState(() {
      _showNearbyPolice = false;
      _showNearbyHospitals = false;
      _showNearbyFireStations = false;
    });
  }

  void _clearRoute() {
    debugPrint('❌ Clearing route');
    setState(() {
      _showDirections = false;
      _selectedDestination = null;
      _polylines = {};
      if (_currentPosition != null) {
        _markers = {
          Marker(
            markerId: const MarkerId('current_location'),
            position: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            infoWindow: const InfoWindow(title: 'Your Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          ),
        };
      }
    });

    // Reset camera to current location
    if (_currentPosition != null) {
      _mapController.future.then((controller) {
        controller.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
            16,
          ),
        );
        debugPrint('🗺️ Camera reset to current location');
      });
    }
  }

  void _startSharing() {
    setState(() {
      _isSharingLocation = true;
      _showDurationModal = false;
    });

    // Calculate duration in seconds
    int durationSeconds;
    switch (_selectedDuration) {
      case '15 Minutes':
        durationSeconds = 15 * 60;
        break;
      case '30 Minutes':
        durationSeconds = 30 * 60;
        break;
      case '1 Hour':
        durationSeconds = 60 * 60;
        break;
      case '2 Hours':
        durationSeconds = 2 * 60 * 60;
        break;
      default:
        durationSeconds = 10 * 60;
    }

    _remainingTime = Duration(seconds: durationSeconds);

    _sharingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (_remainingTime.inSeconds > 0) {
          _remainingTime = Duration(seconds: _remainingTime.inSeconds - 1);
        } else {
          _stopSharing();
        }
      });
    });
  }

  void _stopSharing() {
    setState(() {
      _isSharingLocation = false;
      _showStopConfirmation = false;
      _remainingTime = Duration.zero;
    });
    _sharingTimer?.cancel();
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    String hours = twoDigits(duration.inHours);
    String minutes = twoDigits(duration.inMinutes.remainder(60));
    String seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: SafeArea(
        child: Stack(
          children: [
            // Main Content
            Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0A2463),
                        Color(0xFF1A3A7A),
                      ],
                    ),
                  ),
                  child: const Row(
                    children: [
                      Text(
                        '📍',
                        style: TextStyle(fontSize: 28),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'My Location',
                              style: TextStyle(
                                fontFamily: 'Raleway',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Live tracking active',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFBFD7FF),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Map Section
                Expanded(
                  child: Stack(
                    children: [
                      // Google Map
                      if (_initialCameraPosition != null)
                        GoogleMap(
                          initialCameraPosition: _initialCameraPosition!,
                          onMapCreated: (GoogleMapController controller) {
                            debugPrint('✅ Google Map created successfully');
                            _mapController.complete(controller);
                          },
                          markers: _markers,
                          polylines: _polylines,
                          myLocationEnabled: true,
                          myLocationButtonEnabled: false,
                          zoomControlsEnabled: false,
                          compassEnabled: false,
                          mapToolbarEnabled: false,
                        )
                      else if (_isLoadingLocation)
                        const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text(
                                'Getting your location...',
                                style: TextStyle(
                                  color: Color(0xFF0A2463),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (_mapError)
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.location_off,
                                  size: 64,
                                  color: Color(0xFFE63946),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Location Error',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0A2463),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _errorMessage,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF718096),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _getCurrentLocation,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0A2463),
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 16),
                              Text(
                                'Loading map...',
                                style: TextStyle(
                                  color: Color(0xFF0A2463),
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                      // Directions Info Panel
                      if (_showDirections && _selectedDestination != null)
                        Positioned(
                          top: 16,
                          left: 16,
                          right: 16,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 20,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0A2463),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  child: const Text(
                                    '🧭',
                                    style: TextStyle(fontSize: 20),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                const Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Navigation Active',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: Color(0xFF0A2463),
                                        ),
                                      ),
                                      Text(
                                        'Following route to destination',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF718096),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  onTap: _clearRoute,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFF5F5),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.all(10),
                                    child: const Text(
                                      '✕',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Color(0xFFE63946),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                      // Bottom Action Sheet
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(24),
                              topRight: Radius.circular(24),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.1),
                                blurRadius: 20,
                                offset: const Offset(0, -4),
                              ),
                            ],
                          ),
                          child: SingleChildScrollView(
                            padding: EdgeInsets.only(
                              left: 20,
                              right: 20,
                              top: 20,
                              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Location Sharing Section
                                if (_isSharingLocation) ...[
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFFFFF5F5), Color(0xFFFFECEC)],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: const Color(0xFFFECACA)),
                                    ),
                                    padding: const EdgeInsets.all(16),
                                    margin: const EdgeInsets.only(bottom: 14),
                                    child: Column(
                                      children: [
                                        const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              '🔴',
                                              style: TextStyle(fontSize: 16),
                                            ),
                                            SizedBox(width: 8),
                                            Text(
                                              'Location Sharing Active',
                                              style: TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFFE63946),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          'Remaining: ${_formatDuration(_remainingTime)}',
                                          style: const TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0A2463),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Duration: $_selectedDuration',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF718096),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton(
                                      onPressed: () {
                                        setState(() {
                                          _showStopConfirmation = true;
                                        });
                                      },
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: Color(0xFFE63946), width: 2),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(14),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 14),
                                      ),
                                      child: const Text(
                                        'Stop Sharing',
                                        style: TextStyle(
                                          color: Color(0xFFE63946),
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ] else ...[
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: [Color(0xFFE63946), Color(0xFFC1121F)],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: const Color(0xFFE63946).withOpacity(0.35),
                                          blurRadius: 15,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    width: double.infinity,
                                    child: ElevatedButton(
                                      onPressed: () {
                                        setState(() {
                                          _showDurationModal = true;
                                        });
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        padding: const EdgeInsets.symmetric(vertical: 16),
                                        elevation: 0,
                                        shadowColor: Colors.transparent,
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '📡',
                                            style: TextStyle(fontSize: 18),
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Share Live Location',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 16,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 16),

                                // Nearby Services Section
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Nearby Services',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0A2463),
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Nearby Hospitals Card
                                _buildPremiumServiceCard(
                                  icon: '🏥',
                                  label: 'Nearby Hospitals',
                                  bgColor: const Color(0xFFFFF5F5),
                                  borderColor: const Color(0xFFFECACA),
                                  textColor: const Color(0xFFC1121F),
                                  onTap: () {
                                    setState(() {
                                      _showNearbyHospitals = true;
                                    });
                                  },
                                ),
                                const SizedBox(height: 10),

                                // Nearby Police Stations Card
                                _buildPremiumServiceCard(
                                  icon: '👮',
                                  label: 'Nearby Police Stations',
                                  bgColor: const Color(0xFFEBF2FF),
                                  borderColor: const Color(0xFFBFD7FF),
                                  textColor: const Color(0xFF0A2463),
                                  onTap: () {
                                    setState(() {
                                      _showNearbyPolice = true;
                                    });
                                  },
                                ),
                                const SizedBox(height: 10),

                                // Nearby Fire Stations Card
                                _buildPremiumServiceCard(
                                  icon: '🚒',
                                  label: 'Nearby Fire Stations',
                                  bgColor: const Color(0xFFFFF8F0),
                                  borderColor: const Color(0xFFFED7AA),
                                  textColor: const Color(0xFFDC2626),
                                  onTap: () {
                                    setState(() {
                                      _showNearbyFireStations = true;
                                    });
                                  },
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Duration Selection Modal
            if (_showDurationModal)
              _buildDurationModal(),

            // Stop Sharing Confirmation Modal
            if (_showStopConfirmation)
              _buildStopConfirmationModal(),

            // Nearby Police Modal
            if (_showNearbyPolice)
              _buildNearbyLocationsModal(
                title: 'Nearby Police Stations',
                locations: _sortNearbyLocations(_nearbyPolice),
                icon: '👮',
                onClose: () {
                  setState(() {
                    _showNearbyPolice = false;
                  });
                },
              ),

            // Nearby Hospitals Modal
            if (_showNearbyHospitals)
              _buildNearbyLocationsModal(
                title: 'Nearby Hospitals',
                locations: _sortNearbyLocations(_nearbyHospitals),
                icon: '🏥',
                onClose: () {
                  setState(() {
                    _showNearbyHospitals = false;
                  });
                },
              ),

            // Nearby Fire Stations Modal
            if (_showNearbyFireStations)
              _buildNearbyLocationsModal(
                title: 'Nearby Fire Stations',
                locations: _sortNearbyLocations(_nearbyFireStations),
                icon: '🚒',
                onClose: () {
                  setState(() {
                    _showNearbyFireStations = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPremiumServiceCard({
    required String icon,
    required String label,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [bgColor, bgColor.withOpacity(0.8)],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: borderColor.withOpacity(0.2),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: textColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(12),
              child: Text(
                icon,
                style: const TextStyle(fontSize: 24),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap to view nearby',
                    style: TextStyle(
                      fontSize: 12,
                      color: textColor.withOpacity(0.7),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              decoration: BoxDecoration(
                color: textColor,
                borderRadius: BorderRadius.circular(8),
              ),
              padding: const EdgeInsets.all(8),
              child: const Text(
                '›',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationModal() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showDurationModal = false;
        });
      },
      child: Container(
        color: Colors.black.withOpacity(0.55),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Share location for how long?',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      color: Color(0xFF0A2463),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...['15 Minutes', '30 Minutes', '1 Hour', '2 Hours', 'Until Stopped'].map((duration) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedDuration = duration;
                          });
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            color: _selectedDuration == duration
                                ? const Color(0xFFEBF2FF)
                                : const Color(0xFFF7FAFC),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: _selectedDuration == duration
                                  ? const Color(0xFF0A2463)
                                  : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                          child: Text(
                            duration,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _selectedDuration == duration
                                  ? const Color(0xFF0A2463)
                                  : const Color(0xFF4A5568),
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 9),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _startSharing,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE63946),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        'Start Sharing',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStopConfirmationModal() {
    return GestureDetector(
      onTap: () {
        setState(() {
          _showStopConfirmation = false;
        });
      },
      child: Container(
        color: Colors.black.withOpacity(0.55),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Stop Location Sharing?',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 17,
                      color: Color(0xFF0A2463),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your location will no longer be shared with your emergency contacts.',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF718096),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _showStopConfirmation = false;
                            });
                          },
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFFE63946), width: 2),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: const Text(
                            'Continue Sharing',
                            style: TextStyle(
                              color: Color(0xFFE63946),
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _stopSharing,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE63946),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                          child: const Text(
                            'Stop Sharing',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNearbyLocationsModal({
    required String title,
    required List<Map<String, dynamic>> locations,
    required String icon,
    required VoidCallback onClose,
  }) {
    return GestureDetector(
      onTap: onClose,
      child: Container(
        color: Colors.black.withOpacity(0.55),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: GestureDetector(
            onTap: () {},
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(24),
                  topRight: Radius.circular(24),
                ),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$icon $title',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 17,
                          color: Color(0xFF0A2463),
                        ),
                      ),
                      GestureDetector(
                        onTap: onClose,
                        child: const Text(
                          '✕',
                          style: TextStyle(
                            fontSize: 20,
                            color: Color(0xFFA0AEC0),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ...locations.map((location) {
                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      location['name'],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                        color: Color(0xFF0A2463),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Row(
                                      children: [
                                        const Text(
                                          '📍',
                                          style: TextStyle(fontSize: 12),
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          location['distance'],
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF718096),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      location['address'],
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFF718096),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () async {
                                    final Uri launchUri = Uri(
                                      scheme: 'tel',
                                      path: location['phone'],
                                    );
                                    if (!await launchUrl(launchUri)) {
                                      // Handle error
                                    }
                                  },
                                  icon: const Text('📞'),
                                  label: const Text('Call'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFF0A2463),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () {
                                    if (location['lat'] != null && location['lng'] != null && _currentPosition != null) {
                                      Navigator.pushNamed(
                                        context,
                                        '/navigation',
                                        arguments: {
                                          'startLocation': LatLng(
                                            _currentPosition!.latitude,
                                            _currentPosition!.longitude,
                                          ),
                                          'destination': LatLng(
                                            location['lat'],
                                            location['lng'],
                                          ),
                                          'destinationName': location['name'],
                                        },
                                      );
                                    }
                                  },
                                  icon: const Text('🧭'),
                                  label: const Text('Directions'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color(0xFFE63946),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    padding: const EdgeInsets.symmetric(vertical: 8),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
