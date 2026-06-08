import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'dart:convert';
import '../services/emergency_audio_service.dart';
import '../services/auth_service.dart';

class AlertReceiverScreen extends StatefulWidget {
  final Map<String, dynamic> alertData;
  
  const AlertReceiverScreen({super.key, required this.alertData});

  @override
  State<AlertReceiverScreen> createState() => _AlertReceiverScreenState();
}

class _AlertReceiverScreenState extends State<AlertReceiverScreen> {
  final AuthService _authService = AuthService();
  bool _isPlaying = true;
  bool _showProfileModal = false;

  @override
  void initState() {
    super.initState();
    _startAlert();
  }

  void _startAlert() {
    // Start continuous vibration and ringtone
    Vibration.vibrate(duration: 200);
    EmergencyAudioService().startEmergencyAlert();
    
    // Repeat vibration
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_isPlaying && mounted) {
        _startAlert();
      }
    });
  }

  void _stopAlert() {
    setState(() {
      _isPlaying = false;
    });
    Vibration.cancel();
    EmergencyAudioService().stopEmergencyAlert();
  }

  Future<void> _markAsReceived() async {
    try {
      await _authService.markAlertAsReceived(widget.alertData['id']);
      _stopAlert();
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      print('Error marking alert as received: $e');
    }
  }

  @override
  void dispose() {
    _stopAlert();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1F5C),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      _stopAlert();
                      Navigator.pop(context);
                    },
                    child: const Text(
                      '✕',
                      style: TextStyle(
                        fontSize: 28,
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'EMERGENCY ALERT',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const SizedBox(height: 20),
                    // Alert Icon
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(50),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 2,
                        ),
                      ),
                      child: const Center(
                        child: Text(
                          '🚨',
                          style: TextStyle(fontSize: 50),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Alert Type
                    Text(
                      widget.alertData['emergencyType'] ?? 'Emergency Alert',
                      style: const TextStyle(
                        fontFamily: 'Raleway',
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFFE63946),
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    // Alert Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.15),
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Profile picture and details side by side
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Profile picture
                              GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _showProfileModal = true;
                                  });
                                },
                                child: Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(40),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.3),
                                      width: 2,
                                    ),
                                  ),
                                  child: widget.alertData['senderProfileImage'] != null &&
                                      widget.alertData['senderProfileImage'].toString().isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(40),
                                          child: Image.memory(
                                            base64Decode(widget.alertData['senderProfileImage']),
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return const Icon(
                                                Icons.person,
                                                size: 40,
                                                color: Colors.white,
                                              );
                                            },
                                          ),
                                        )
                                      : const Icon(
                                          Icons.person,
                                          size: 40,
                                          color: Colors.white,
                                        ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              // User details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '👤 ${widget.alertData['senderName'] ?? 'Unknown'}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '📞 ${widget.alertData['senderPhone'] ?? 'N/A'}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      '🩸 ${widget.alertData['senderBloodGroup'] ?? '--'}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Location
                          if (widget.alertData['location'] != null)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  '📍 Location',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFFBFD7FF),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  widget.alertData['location']['address'] ?? 'Location shared',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Lat: ${widget.alertData['location']['latitude']?.toString() ?? '0.0'}, Lng: ${widget.alertData['location']['longitude']?.toString() ?? '0.0'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFFBFD7FF),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 16),
                          // Timestamp
                          Text(
                            '⏰ ${_formatTimestamp(widget.alertData['timestamp'])}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFBFD7FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // RECEIVED Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _markAsReceived,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF38A169),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'RECEIVED',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      // Profile Modal
      if (_showProfileModal) _buildProfileModal(),
    ],
  ),
);
  }

  Widget _buildProfileModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _showProfileModal = false;
              });
            },
            child: Container(
              color: Colors.transparent,
              height: MediaQuery.of(context).size.height * 0.15,
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(24),
                topRight: Radius.circular(24),
              ),
            ),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Sender Profile',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                ),
                const SizedBox(height: 20),
                // Profile picture
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEBF2FF),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: const Color(0xFF0A2463),
                      width: 2,
                    ),
                  ),
                  child: widget.alertData['senderProfileImage'] != null &&
                      widget.alertData['senderProfileImage'].toString().isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(50),
                          child: Image.memory(
                            base64Decode(widget.alertData['senderProfileImage']),
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.person,
                                size: 50,
                                color: Color(0xFF0A2463),
                              );
                            },
                          ),
                        )
                      : const Icon(
                          Icons.person,
                          size: 50,
                          color: Color(0xFF0A2463),
                        ),
                ),
                const SizedBox(height: 20),
                // Profile details
                _buildProfileRow('Name', widget.alertData['senderName'] ?? 'Unknown'),
                _buildProfileRow('Phone', widget.alertData['senderPhone'] ?? 'N/A'),
                _buildProfileRow('Blood Group', widget.alertData['senderBloodGroup'] ?? '--'),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _showProfileModal = false;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0A2463),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Color(0xFF718096),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF0A2463),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(dynamic timestamp) {
    if (timestamp == null) return 'Just now';
    final now = DateTime.now();
    final alertTime = timestamp is DateTime ? timestamp : DateTime.now();
    final difference = now.difference(alertTime);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) return '${difference.inHours} hours ago';
    return '${difference.inDays} days ago';
  }
}
