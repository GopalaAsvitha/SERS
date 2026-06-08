import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import '../services/auth_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final AuthService _authService = AuthService();
  final List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      // Load emergency alerts
      final alerts = await _authService.getUserAlerts(user.uid);
      
      // Load blood requests (as requester)
      final bloodRequests = await _authService.getUserBloodRequests(user.uid);
      
      // Load blood responses (as donor)
      final userBloodGroup = await _authService.getUserData(user.uid);
      final bloodResponses = <Map<String, dynamic>>[];
      if (userBloodGroup != null && userBloodGroup['bloodGroup'] != null) {
        final requestsForDonor = await _authService.getBloodRequestsForDonor(userBloodGroup['bloodGroup']);
        for (final request in requestsForDonor) {
          final responses = await _authService.getBloodResponses(request['id']);
          for (final response in responses) {
            if (response['donorUid'] == user.uid) {
              bloodResponses.add(response);
            }
          }
        }
      }
      
      // Load emotional support alerts
      final emotionalSupportAlerts = await _authService.getEmotionalSupportAlerts(user.uid);
      
      if (mounted) {
        setState(() {
          _notifications.clear();
          
          // Add emergency alerts
          for (final alert in alerts) {
            _notifications.add({
              'id': alert['id'],
              'type': 'alert',
              'title': alert['emergencyType'] ?? 'Emergency Alert',
              'message': '${alert['senderName']} - ${alert['senderPhone']}',
              'time': _formatTimestamp(alert['timestamp']),
              'icon': '🚨',
              'color': const Color(0xFFFFF5F5),
              'borderColor': const Color(0xFFFECACA),
              'senderName': alert['senderName'],
              'senderPhone': alert['senderPhone'],
              'senderBloodGroup': alert['senderBloodGroup'],
              'senderProfileImage': alert['senderProfileImage'],
              'location': alert['location'],
              'receivedStatus': alert['receivedStatus'] ?? false,
            });
          }
          
          // Add blood requests
          for (final request in bloodRequests) {
            _notifications.add({
              'id': request['id'],
              'type': 'blood_request',
              'title': '🩸 Blood Request',
              'message': '${request['patientName']} - ${request['bloodGroup']}',
              'time': _formatTimestamp(request['timestamp']),
              'icon': '🩸',
              'color': const Color(0xFFEBF2FF),
              'borderColor': const Color(0xFFBFDBFE),
              'patientName': request['patientName'],
              'bloodGroup': request['bloodGroup'],
              'hospitalAddress': request['hospitalAddress'],
              'requesterName': request['requesterName'],
              'requesterPhone': request['requesterPhone'],
              'status': request['status'],
            });
          }
          
          // Add blood responses (donor accepted)
          for (final response in bloodResponses) {
            _notifications.add({
              'id': response['id'],
              'type': 'blood_response',
              'title': '✅ Donor Accepted',
              'message': 'Your blood request has been accepted',
              'time': _formatTimestamp(response['acceptedAt']),
              'icon': '✅',
              'color': const Color(0xFFF0FFF4),
              'borderColor': const Color(0xFF9AE6B4),
              'donorName': response['donorName'],
              'donorPhone': response['donorPhone'],
              'bloodGroup': response['bloodGroup'],
            });
          }
          
          // Add emotional support alerts
          for (final alert in emotionalSupportAlerts) {
            _notifications.add({
              'id': alert['id'],
              'type': 'emotional_support',
              'title': '💙 Emotional Support',
              'message': alert['supportMessage'] ?? 'Your loved one may need emotional support',
              'time': _formatTimestamp(alert['timestamp']),
              'icon': '💙',
              'color': const Color(0xFFEBF8FF),
              'borderColor': const Color(0xFF90CDF4),
              'senderName': alert['senderName'],
              'senderPhone': alert['senderPhone'],
              'senderBloodGroup': alert['senderBloodGroup'],
              'senderProfileImage': alert['senderProfileImage'],
              'location': alert['location'],
              'receivedStatus': alert['receivedStatus'] ?? false,
            });
          }
          
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Column(
        children: [
          // Top Bar
          Container(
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
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 18),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                  },
                  child: const Text(
                    '←',
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Notifications',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE63946),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_notifications.length}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Filter Tabs
                  Row(
                    children: [
                      _buildFilterTab('All'),
                      const SizedBox(width: 8),
                      _buildFilterTab('Alerts'),
                      const SizedBox(width: 8),
                      _buildFilterTab('Blood'),
                      const SizedBox(width: 8),
                      _buildFilterTab('Support'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Notifications List
                  ..._getFilteredNotifications().map((notification) => _buildNotificationCard(notification)).toList(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTab(String label) {
    final isSelected = _selectedFilter == label;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedFilter = label;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF0A2463) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? const Color(0xFF0A2463) : const Color(0xFFE2E8F0),
              width: 1.5,
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isSelected ? Colors.white : const Color(0xFF0A2463),
            ),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredNotifications() {
    // Remove duplicates by ensuring unique IDs
    final uniqueNotifications = <String, Map<String, dynamic>>{};
    for (final notification in _notifications) {
      final id = notification['id'].toString();
      if (!uniqueNotifications.containsKey(id)) {
        uniqueNotifications[id] = notification;
      }
    }
    final deduplicatedList = uniqueNotifications.values.toList();

    if (_selectedFilter == 'All') {
      return deduplicatedList;
    } else if (_selectedFilter == 'Alerts') {
      return deduplicatedList.where((n) => n['type'] == 'alert').toList();
    } else if (_selectedFilter == 'Blood') {
      return deduplicatedList.where((n) => n['type'] == 'blood_request' || n['type'] == 'blood_response').toList();
    } else if (_selectedFilter == 'Support') {
      return deduplicatedList.where((n) => n['type'] == 'emotional_support').toList();
    }
    return deduplicatedList;
  }

  Widget _buildNotificationCard(Map<String, dynamic> notification) {
    final type = notification['type'] as String;
    final receivedStatus = notification['receivedStatus'] as bool?;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: notification['color'],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: notification['borderColor'],
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A2463).withOpacity(0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Center(
                  child: Text(
                    notification['icon'],
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notification['title'],
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0A2463),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification['message'],
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF4A5568),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          notification['time'],
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF718096),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (type == 'alert' && receivedStatus == true)
                          const Text(
                            '✓ Received',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF38A169),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        if (type == 'blood_request' && notification['status'] == 'cancelled')
                          const Text(
                            '✕ Cancelled',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFFE63946),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          // Additional details based on type
          if (type == 'alert' && notification['senderBloodGroup'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Text(
                    '🩸 ${notification['senderBloodGroup']}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (notification['location'] != null)
                    Text(
                      '📍 ${notification['location']['address'] ?? 'Location shared'}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF4A5568),
                      ),
                    ),
                ],
              ),
            ),
          if (type == 'blood_request')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '🏥 ${notification['hospitalAddress'] ?? 'Hospital'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '👤 Requester: ${notification['requesterName'] ?? 'Unknown'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                    ),
                  ),
                ],
              ),
            ),
          if (type == 'blood_response')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '👤 Donor: ${notification['donorName'] ?? 'Unknown'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '� ${notification['donorPhone'] ?? 'N/A'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                    ),
                  ),
                ],
              ),
            ),
          if (type == 'emotional_support')
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notification['location'] != null)
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          size: 12,
                          color: Color(0xFF4A5568),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            notification['location']['address'] ?? 'Location shared',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF4A5568),
                            ),
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 4),
                  Text(
                    ' ${notification['senderName'] ?? 'Unknown'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF4A5568),
                    ),
                  ),
                ],
              ),
            ),
          // Action buttons
          if ((type == 'alert' || type == 'emotional_support') && receivedStatus == false)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => _markAsReceived(notification['id']),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: type == 'emotional_support' ? const Color(0xFF4A90E2) : const Color(0xFF38A169),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'RECEIVED',
                        style: TextStyle(
                          fontSize: 11,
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

  Future<void> _markAsReceived(String alertId) async {
    try {
      // Check if this is an emotional support alert
      final notification = _notifications.firstWhere((n) => n['id'] == alertId, orElse: () => {});
      final type = notification['type'] as String?;
      
      if (type == 'emotional_support') {
        await _authService.markEmotionalSupportAlertAsReceived(alertId);
      } else {
        await _authService.markAlertAsReceived(alertId);
      }
      
      await _loadNotifications();
    } catch (e) {
      print('Error marking alert as received: $e');
    }
  }
}
