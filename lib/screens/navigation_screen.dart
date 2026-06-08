import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class NavigationScreen extends StatefulWidget {
  final LatLng startLocation;
  final LatLng destination;
  final String destinationName;

  const NavigationScreen({
    super.key,
    required this.startLocation,
    required this.destination,
    required this.destinationName,
  });

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final Completer<GoogleMapController> _mapController = Completer<GoogleMapController>();
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  String _distance = '';
  String _duration = '';
  bool _isLoadingRoute = true;

  @override
  void initState() {
    super.initState();
    _initializeRoute();
  }

  Future<void> _initializeRoute() async {
    try {
      // Try to get directions from Google Directions API
      final routeData = await _getDirections();
      
      if (routeData != null) {
        setState(() {
          _distance = routeData['distance'];
          _duration = routeData['duration'];
          _polylines = {
            Polyline(
              polylineId: const PolylineId('route'),
              points: routeData['points'],
              color: const Color(0xFF0A2463),
              width: 6,
              endCap: Cap.roundCap,
              startCap: Cap.roundCap,
              jointType: JointType.round,
            ),
          };
          _isLoadingRoute = false;
        });
      } else {
        // Fallback to straight line if API fails
        _fallbackToStraightLine();
      }
    } catch (e) {
      debugPrint('Error getting directions: $e');
      // Fallback to straight line if API fails
      _fallbackToStraightLine();
    }

    // Add markers
    setState(() {
      _markers = {
        Marker(
          markerId: const MarkerId('start'),
          position: widget.startLocation,
          infoWindow: const InfoWindow(title: 'Your Location'),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
        ),
        Marker(
          markerId: const MarkerId('destination'),
          position: widget.destination,
          infoWindow: InfoWindow(title: widget.destinationName),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
        ),
      };
    });

    // Fit camera to show both points
    _fitCamera();
  }

  void _fallbackToStraightLine() {
    final distanceInMeters = _calculateDistance(
      widget.startLocation.latitude,
      widget.startLocation.longitude,
      widget.destination.latitude,
      widget.destination.longitude,
    );
    _distance = _formatDistance(distanceInMeters);
    
    final distanceInKm = distanceInMeters / 1000;
    final durationInMinutes = (distanceInKm / 30) * 60;
    _duration = _formatDuration(durationInMinutes);

    setState(() {
      _polylines = {
        Polyline(
          polylineId: const PolylineId('route'),
          points: [widget.startLocation, widget.destination],
          color: const Color(0xFF0A2463),
          width: 6,
          endCap: Cap.roundCap,
          startCap: Cap.roundCap,
          jointType: JointType.round,
        ),
      };
      _isLoadingRoute = false;
    });
  }

  Future<Map<String, dynamic>?> _getDirections() async {
    final String apiKey = 'YOUR_GOOGLE_MAPS_API_KEY_HERE';
    
    if (apiKey == 'YOUR_GOOGLE_MAPS_API_KEY_HERE') {
      debugPrint('⚠️ Google Maps API key not configured, using straight line');
      return null;
    }

    final String url = 'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${widget.startLocation.latitude},${widget.startLocation.longitude}'
        '&destination=${widget.destination.latitude},${widget.destination.longitude}'
        '&mode=driving'
        '&key=$apiKey';

    try {
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        
        if (data['status'] == 'OK' && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final leg = route['legs'][0];
          
          final distanceText = leg['distance']['text'];
          final durationText = leg['duration']['text'];
          final encodedPolyline = route['overview_polyline']['points'];
          
          final points = _decodePolyline(encodedPolyline);
          
          debugPrint('✅ Got directions from Google API: $distanceText, $durationText');
          
          return {
            'distance': distanceText,
            'duration': durationText,
            'points': points,
          };
        } else {
          debugPrint('❌ Directions API returned error: ${data['status']}');
          return null;
        }
      } else {
        debugPrint('❌ Directions API request failed: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error calling Directions API: $e');
      return null;
    }
  }

  List<LatLng> _decodePolyline(String encoded) {
    List<LatLng> points = [];
    int index = 0;
    int len = encoded.length;
    int lat = 0;
    int lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      points.add(LatLng(lat / 1E5, lng / 1E5));
    }

    return points;
  }

  double _calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const double earthRadius = 6371000;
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

  String _formatDistance(double distanceInMeters) {
    if (distanceInMeters < 1000) {
      return '${distanceInMeters.toStringAsFixed(0)} m';
    } else {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)} km';
    }
  }

  String _formatDuration(double minutes) {
    if (minutes < 60) {
      return '${minutes.toStringAsFixed(0)} min';
    } else {
      final hours = (minutes / 60).floor();
      final mins = (minutes % 60).floor();
      return '${hours}h ${mins}min';
    }
  }

  Future<void> _fitCamera() async {
    final controller = await _mapController.future;
    
    LatLngBounds bounds = LatLngBounds(
      southwest: LatLng(
        widget.startLocation.latitude < widget.destination.latitude
            ? widget.startLocation.latitude
            : widget.destination.latitude,
        widget.startLocation.longitude < widget.destination.longitude
            ? widget.startLocation.longitude
            : widget.destination.longitude,
      ),
      northeast: LatLng(
        widget.startLocation.latitude > widget.destination.latitude
            ? widget.startLocation.latitude
            : widget.destination.latitude,
        widget.startLocation.longitude > widget.destination.longitude
            ? widget.startLocation.longitude
            : widget.destination.longitude,
      ),
    );
    
    controller.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full-screen map
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: widget.startLocation,
              zoom: 14,
            ),
            onMapCreated: (GoogleMapController controller) {
              _mapController.complete(controller);
              _fitCamera();
            },
            markers: _markers,
            polylines: _polylines,
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: true,
            compassEnabled: true,
            mapToolbarEnabled: false,
          ),

          // Top navigation info bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF0A2463).withOpacity(0.95),
                    const Color(0xFF0A2463).withOpacity(0.0),
                  ],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 50, 16, 20),
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Back button
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 10,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(12),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Color(0xFF0A2463),
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Destination info
                    Container(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Navigating to',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF718096),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.destinationName,
                            style: const TextStyle(
                              fontSize: 18,
                              color: Color(0xFF0A2463),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEBF2FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.directions_car,
                                      size: 18,
                                      color: Color(0xFF0A2463),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _distance,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF0A2463),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEBF2FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.access_time,
                                      size: 18,
                                      color: Color(0xFF0A2463),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      _duration,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF0A2463),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom navigation controls
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.white.withOpacity(0.95),
                    Colors.white.withOpacity(0.0),
                  ],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 30),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0A2463), Color(0xFF1A3A7A)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0A2463).withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.navigation,
                              color: Colors.white,
                              size: 24,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'Start Navigation',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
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
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close,
                          color: Color(0xFFE63946),
                          size: 28,
                        ),
                        padding: const EdgeInsets.all(16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
