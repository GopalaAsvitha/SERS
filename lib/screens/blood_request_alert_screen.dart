import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/emergency_audio_service.dart';
import '../services/auth_service.dart';

class BloodRequestAlertScreen extends StatefulWidget {
  final Map<String, dynamic> requestData;
  
  const BloodRequestAlertScreen({super.key, required this.requestData});

  @override
  State<BloodRequestAlertScreen> createState() => _BloodRequestAlertScreenState();
}

class _BloodRequestAlertScreenState extends State<BloodRequestAlertScreen> {
  final AuthService _authService = AuthService();
  bool _isPlaying = true;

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

  Future<void> _acceptRequest() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userData = await _authService.getUserData(user.uid);
      if (userData == null) return;

      final responseId = await _authService.acceptBloodRequest(
        requestId: widget.requestData['id'],
        donorUid: user.uid,
        donorName: '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}',
        donorPhone: userData['phone'] ?? '',
        bloodGroup: userData['bloodGroup'] ?? '',
        requesterUid: widget.requestData['requesterUid'],
      );

      _stopAlert();
      if (mounted) {
        // Navigate back and show success
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Blood request accepted! Requester has been notified.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('Error accepting blood request: $e');
    }
  }

  void _cancelRequest() {
    _stopAlert();
    if (mounted) {
      Navigator.pop(context);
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
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _cancelRequest,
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
                    '🩸 Blood Request',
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
                          '🩸',
                          style: TextStyle(fontSize: 50),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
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
                          const Text(
                            '🩸 Blood Required',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFE63946),
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildDetailRow('Patient Name', widget.requestData['patientName'] ?? 'Unknown'),
                          _buildDetailRow('Blood Group', widget.requestData['bloodGroup'] ?? '--'),
                          _buildDetailRow('Hospital', widget.requestData['hospitalAddress'] ?? 'N/A'),
                          _buildDetailRow('Requester', widget.requestData['requesterName'] ?? 'Unknown'),
                          _buildDetailRow('Phone', widget.requestData['requesterPhone'] ?? 'N/A'),
                          const SizedBox(height: 12),
                          Text(
                            '⏰ ${_formatTimestamp(widget.requestData['timestamp'])}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFFBFD7FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _acceptRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF38A169),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              '✅ ACCEPT',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _cancelRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFE63946),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              '❌ CANCEL',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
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
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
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
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFFBFD7FF),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.white,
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
    final requestTime = timestamp is DateTime ? timestamp : DateTime.now();
    final difference = now.difference(requestTime);
    
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) return '${difference.inMinutes} min ago';
    if (difference.inHours < 24) return '${difference.inHours} hours ago';
    return '${difference.inDays} days ago';
  }
}
