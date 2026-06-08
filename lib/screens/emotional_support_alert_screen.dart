import 'package:flutter/material.dart';
import 'package:vibration/vibration.dart';
import 'dart:convert';
import '../services/emergency_audio_service.dart';
import '../services/auth_service.dart';

class EmotionalSupportAlertScreen extends StatefulWidget {
  final Map<String, dynamic> alertData;
  
  const EmotionalSupportAlertScreen({super.key, required this.alertData});

  @override
  State<EmotionalSupportAlertScreen> createState() => _EmotionalSupportAlertScreenState();
}

class _EmotionalSupportAlertScreenState extends State<EmotionalSupportAlertScreen> {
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

  Future<void> _markAsReceived() async {
    try {
      await _authService.markEmotionalSupportAlertAsReceived(widget.alertData['id']);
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
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _markAsReceived,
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
                    '💙 Emotional Support',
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
                          '💙',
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
                            '💙 Emotional Support Needed',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF4A90E2),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Profile picture and details
                          Row(
                            children: [
                              // Profile picture
                              Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(30),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.3),
                                    width: 2,
                                  ),
                                ),
                                child: widget.alertData['senderProfileImage'] != null &&
                                    widget.alertData['senderProfileImage'].toString().isNotEmpty
                                    ? ClipRRect(
                                        borderRadius: BorderRadius.circular(30),
                                        child: Image.memory(
                                          base64Decode(widget.alertData['senderProfileImage']),
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return const Icon(
                                              Icons.person,
                                              size: 30,
                                              color: Colors.white,
                                            );
                                          },
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person,
                                        size: 30,
                                        color: Colors.white,
                                      ),
                              ),
                              const SizedBox(width: 16),
                              // User details
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '👤 ${widget.alertData['senderName'] ?? 'Unknown'}',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      '🩸 ${widget.alertData['senderBloodGroup'] ?? '--'}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFFBFD7FF),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          // Support message
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              widget.alertData['supportMessage'] ?? 'Your loved one may need emotional support right now.',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                                height: 1.4,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          // Location
                          if (widget.alertData['location'] != null)
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on,
                                  size: 16,
                                  color: Color(0xFFBFD7FF),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    widget.alertData['location']['address'] ?? 'Location shared',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFBFD7FF),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),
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
                    // Action Button
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _markAsReceived,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A90E2),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          '✅ RECEIVED',
                          style: TextStyle(
                            fontSize: 16,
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
