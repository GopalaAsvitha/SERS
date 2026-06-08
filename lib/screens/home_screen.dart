import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'dart:convert';
import '../services/emergency_audio_service.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';
import '../services/push_notification_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  bool _showSOSModal = false;
  bool _showAlertSentModal = false;
  bool _showLogoutModal = false;
  int _sosCount = 10;
  String _sosType = '🚨 Emergency Alert';
  Timer? _vibrationTimer;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final AuthService _authService = AuthService();
  final PushNotificationService _pushNotificationService = PushNotificationService();
  
  Map<String, dynamic>? _userData;
  bool _isLoadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _initializePushNotifications();
    _updateFCMToken();
  }

  Future<void> _updateFCMToken() async {
    try {
      print('🔔 [FCM] Updating FCM token for current user...');
      final messaging = FirebaseMessaging.instance;
      final token = await messaging.getToken();
      
      if (token != null && token.isNotEmpty) {
        print('🔔 [FCM] Token obtained, saving to Firestore...');
        await _authService.updateFCMToken(token);
        print('✅ [FCM] FCM token updated successfully: ${token.substring(0, 20)}...');
      } else {
        print('❌ [FCM] ERROR: FCM token is null or empty!');
      }
      
      // Listen for token refresh
      messaging.onTokenRefresh.listen((newToken) {
        print('🔔 [FCM] Token refreshed, updating Firestore...');
        _authService.updateFCMToken(newToken);
        print('✅ [FCM] FCM token refreshed successfully: ${newToken.substring(0, 20)}...');
      });
    } catch (e) {
      print('❌ [FCM] Error updating FCM token: $e');
    }
  }

  Future<void> _initializePushNotifications() async {
    await _pushNotificationService.initialize();
    
    // Set up callback for incoming alerts
    _pushNotificationService.onAlertReceived = (alertData) {
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/alert-receiver',
          arguments: {'alertData': alertData},
        );
      }
    };

    // Set up callback for blood requests
    _pushNotificationService.onBloodRequestReceived = (requestData) {
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/blood-request-alert',
          arguments: {'requestData': requestData},
        );
      }
    };

    // Set up callback for donor accepted notifications
    _pushNotificationService.onDonorAcceptedReceived = (responseData) {
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/donor-accepted',
          arguments: {'response': responseData},
        );
      }
    };

    // Set up callback for emotional support alerts
    _pushNotificationService.onEmotionalSupportReceived = (alertData) {
      if (mounted) {
        Navigator.pushNamed(
          context,
          '/emotional-support-alert',
          arguments: {'alertData': alertData},
        );
      }
    };
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final data = await _authService.getUserData(user.uid);
      if (mounted) {
        setState(() {
          _userData = data;
          _isLoadingUser = false;
        });
      }
    }
  }

  // Calculate age from date of birth
  int _calculateAge(String dateOfBirth) {
    try {
      if (dateOfBirth.isEmpty) return 0;
      final dob = DateTime.parse(dateOfBirth);
      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month || (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      return age;
    } catch (e) {
      return 0;
    }
  }

  @override
  void dispose() {
    _vibrationTimer?.cancel();
    Vibration.cancel();
    EmergencyAudioService().stopEmergencyAlert();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: const Color(0xFFF0F4FF),
      drawer: _buildDrawer(),
      body: Stack(
        children: [
          // Main Content
          Column(
            children: [
              // Header
              Container(
                padding: const EdgeInsets.fromLTRB(20, 48, 20, 22),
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
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        _scaffoldKey.currentState?.openDrawer();
                      },
                      child: const Text(
                        '☰',
                        style: TextStyle(
                          fontSize: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        children: [
                          _isLoadingUser
                              ? const Text(
                                  'Loading...',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  'Hi, ${_userData?['firstName'] ?? 'User'} 👋',
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                        ],
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE63946),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      child: _isLoadingUser
                          ? const Text(
                              '--',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _userData?['bloodGroup'] ?? '--',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              
              // SOS Button
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
                child: GestureDetector(
                  onTap: () {
                    _triggerSOS();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFFE63946),
                          Color(0xFFC1121F),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE63946).withOpacity(0.5),
                          blurRadius: 35,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 26),
                    width: double.infinity,
                    child: Column(
                      children: [
                        Text(
                          'SOS',
                          style: TextStyle(
                            fontFamily: 'Raleway',
                            fontSize: 52,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            letterSpacing: 8,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'Send instant alert & share location',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.85),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              // Emergency Service Buttons
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              _triggerEmergencyService('Police');
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFF1E3A8A),
                                    Color(0xFF1E40AF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFF1E3A8A).withOpacity(0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Column(
                                children: [
                                  Text(
                                    '👮',
                                    style: TextStyle(fontSize: 36),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'POLICE',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              _triggerEmergencyService('Hospital');
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFDC2626),
                                    Color(0xFFB91C1C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFDC2626).withOpacity(0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Column(
                                children: [
                                  Text(
                                    '🏥',
                                    style: TextStyle(fontSize: 36),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'HOSPITAL',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              _triggerEmergencyService('Fire Station');
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    Color(0xFFEA580C),
                                    Color(0xFFC2410C),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFEA580C).withOpacity(0.4),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              child: Column(
                                children: [
                                  Text(
                                    '🔥',
                                    style: TextStyle(fontSize: 36),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'FIRE',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap specific service for targeted alert',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Press SOS to send emergency alert',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 11,
                    color: const Color(0xFFA0AEC0),
                  ),
                ),
              ),
              
              // Quick Actions Grid
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.0,
                  children: [
                    _buildQuickActionCard(
                      icon: '👮',
                      label: 'Police',
                      bgColor: const Color(0xFFEBF2FF),
                      textColor: const Color(0xFF0A2463),
                      alertType: 'Safety Threat Alert',
                    ),
                    _buildQuickActionCard(
                      icon: '🏥',
                      label: 'Hospital',
                      bgColor: const Color(0xFFFFF5F5),
                      textColor: const Color(0xFFC1121F),
                      alertType: 'Medical Emergency',
                    ),
                    _buildQuickActionCard(
                      icon: '🔥',
                      label: 'Fire\nStation',
                      bgColor: const Color(0xFFF0FFF4),
                      textColor: const Color(0xFF276749),
                      alertType: 'Fire Emergency',
                      iconData: Icons.local_fire_department,
                    ),
                    _buildQuickActionCard(
                      icon: '📞',
                      label: 'Emergency\nContacts',
                      bgColor: const Color(0xFFFEFCE8),
                      textColor: const Color(0xFF744210),
                      alertType: 'Emergency Assistance',
                      iconData: Icons.contacts,
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          
          // SOS Modal
          if (_showSOSModal) _buildSOSModal(),
          
          // Alert Sent Modal
          if (_showAlertSentModal) _buildAlertSentModal(),
          
          // Logout Modal
          if (_showLogoutModal) _buildLogoutModal(),
        ],
      ),
      
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
          
          // Navigate to alerts screen
          if (index == 1) {
            Navigator.pushNamed(context, '/alerts');
          }
          
          // Navigate to donors screen
          if (index == 2) {
            Navigator.pushNamed(context, '/donors');
          }
          
          // Navigate to location screen
          if (index == 3) {
            Navigator.pushNamed(context, '/location');
          }
          
          // Navigate to chat screen
          if (index == 4) {
            Navigator.pushNamed(context, '/chat');
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        selectedItemColor: const Color(0xFFE63946),
        unselectedItemColor: const Color(0xFFA0AEC0),
        elevation: 8,
        items: const [
          BottomNavigationBarItem(
            icon: Text('🏠'),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Text('🚨'),
            label: 'Alerts',
          ),
          BottomNavigationBarItem(
            icon: Text('🩸'),
            label: 'Donors',
          ),
          BottomNavigationBarItem(
            icon: Text('📍'),
            label: 'Location',
          ),
          BottomNavigationBarItem(
            icon: Text('🤖'),
            label: 'SERA AI',
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String icon,
    required String label,
    required Color bgColor,
    required Color textColor,
    String? alertType,
    IconData? iconData,
  }) {
    return GestureDetector(
      onTap: () {
        if (alertType != null) {
          _triggerSOS(alertType);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Opening safe navigation…')),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: bgColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            iconData != null
                ? Icon(
                    iconData,
                    size: 30,
                    color: textColor,
                  )
                : Text(
                    icon,
                    style: const TextStyle(fontSize: 30),
                  ),
            const SizedBox(height: 7),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: textColor,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSOSModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0A2463),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
            ),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  '$_sosType Sending…',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 130,
                  width: 130,
                  child: Stack(
                    children: [
                      // Background circle
                      Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.12),
                            width: 9,
                          ),
                        ),
                      ),
                      // Progress circle
                      Positioned.fill(
                        child: Transform.rotate(
                          angle: -3.14159 / 2,
                          child: CircularProgressIndicator(
                            value: (10 - _sosCount) / 10,
                            strokeWidth: 9,
                            backgroundColor: Colors.transparent,
                            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE63946)),
                          ),
                        ),
                      ),
                      // Count text
                      Center(
                        child: Text(
                          '$_sosCount',
                          style: const TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                            fontFamily: 'Raleway',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      _cancelSOS();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white.withOpacity(0.12),
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withOpacity(0.35),
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text(
                      'Cancel Alert',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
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

  Widget _buildAlertSentModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF0D1F5C),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(32),
                topRight: Radius.circular(32),
              ),
            ),
            padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
            child: Column(
              children: [
                const Text(
                  '🚨',
                  style: TextStyle(fontSize: 62),
                ),
                const SizedBox(height: 8),
                const Text(
                  'ALERT SENT!',
                  style: TextStyle(
                    fontFamily: 'Raleway',
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFE63946),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.15),
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$_sosType',
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFFBFD7FF),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Profile picture and details side by side
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // Profile picture
                          Container(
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
                            child: _userData != null && _userData!['profileImage'] != null && _userData!['profileImage'].toString().isNotEmpty
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(40),
                                    child: Image.memory(
                                      base64Decode(_userData!['profileImage']),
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
                          const SizedBox(width: 16),
                          // User details
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  '👤 ${_userData?['firstName'] ?? 'User'} ${_userData?['lastName'] ?? ''}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '📞 ${_userData?['phone'] ?? '+91 XXXXXXXXXX'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '🩸 ${_userData?['bloodGroup'] ?? '--'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '🎂 Age: ${_calculateAge(_userData?['dateOfBirth'] ?? '')}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '⚧ ${_userData?['gender'] ?? '--'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        '📍 Live location shared\n🔗 sers.app/profile',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white,
                          height: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Emergency contacts have been notified',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF8AA4D0),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      EmergencyAudioService().stopEmergencyAlert();
                      setState(() {
                        _showAlertSentModal = false;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE63946),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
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

  void _triggerSOS([String? type]) {
    setState(() {
      _sosType = type ?? '🚨 Emergency Alert';
      _showSOSModal = true;
      _sosCount = 10;
    });
    
    _startContinuousVibration();
    _startSOSTimer();
  }

  void _triggerEmergencyService(String emergencyType) {
    setState(() {
      _sosType = emergencyType;
      _showSOSModal = true;
      _sosCount = 3; // Shorter countdown for specific services
    });
    
    _startContinuousVibration();
    _startSOSTimer();
  }

  void _startContinuousVibration() async {
    // Start continuous vibration pattern with ringtone
    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      // Government-style strong vibration pattern
      Vibration.vibrate(duration: 200);
      // Play ringtone sound every vibration for emergency
      _playSOSRingtone();
    });
  }

  void _playSOSRingtone() async {
    // Use EmergencyAudioService singleton for proper ringtone + vibration
    await EmergencyAudioService().startEmergencyAlert();
  }

  void _startSOSTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _showSOSModal) {
        setState(() {
          _sosCount--;
        });
        
        if (_sosCount > 0) {
          _startSOSTimer();
        } else {
          _vibrationTimer?.cancel();
          Vibration.cancel();
          EmergencyAudioService().stopEmergencyAlert();
          _sendEmergencyAlert();
          setState(() {
            _showSOSModal = false;
            _showAlertSentModal = true;
          });
        }
      }
    });
  }

  Future<void> _sendEmergencyAlert() async {
    try {
      print('🚨 [ALERT] Sending emergency alert...');
      final user = FirebaseAuth.instance.currentUser;
      if (user == null || _userData == null) {
        print('❌ [ALERT] User or user data is null');
        return;
      }

      // Get current location using location service
      print('🚨 [ALERT] Getting current location...');
      final locationService = LocationService();
      final location = await locationService.getCurrentLocation();
      print('🚨 [ALERT] Location obtained: ${location != null ? "Yes" : "No"}');

      // Check if this is SOS (send to all services) or specific service
      if (_sosType == '🚨 Emergency Alert') {
        // SOS button - send to all 3 services
        print('🚨 [ALERT] SOS button - sending to all services...');
        
        await _authService.createEmergencyServiceAlert(
          senderUid: user.uid,
          senderName: '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}',
          senderPhone: _userData?['phone'] ?? '',
          senderBloodGroup: _userData?['bloodGroup'] ?? '',
          senderProfileImage: _userData?['profileImage'] ?? '',
          emergencyType: 'Police',
          location: location ?? {},
          latitude: location?['latitude'] ?? 0.0,
          longitude: location?['longitude'] ?? 0.0,
        );

        await _authService.createEmergencyServiceAlert(
          senderUid: user.uid,
          senderName: '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}',
          senderPhone: _userData?['phone'] ?? '',
          senderBloodGroup: _userData?['bloodGroup'] ?? '',
          senderProfileImage: _userData?['profileImage'] ?? '',
          emergencyType: 'Hospital',
          location: location ?? {},
          latitude: location?['latitude'] ?? 0.0,
          longitude: location?['longitude'] ?? 0.0,
        );

        await _authService.createEmergencyServiceAlert(
          senderUid: user.uid,
          senderName: '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}',
          senderPhone: _userData?['phone'] ?? '',
          senderBloodGroup: _userData?['bloodGroup'] ?? '',
          senderProfileImage: _userData?['profileImage'] ?? '',
          emergencyType: 'Fire Station',
          location: location ?? {},
          latitude: location?['latitude'] ?? 0.0,
          longitude: location?['longitude'] ?? 0.0,
        );
        
        print('✅ [ALERT] SOS alert sent successfully to all services');
      } else {
        // Specific service button - send only to that service
        print('🚨 [ALERT] Specific service - sending to $_sosType...');
        
        await _authService.createEmergencyServiceAlert(
          senderUid: user.uid,
          senderName: '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}',
          senderPhone: _userData?['phone'] ?? '',
          senderBloodGroup: _userData?['bloodGroup'] ?? '',
          senderProfileImage: _userData?['profileImage'] ?? '',
          emergencyType: _sosType,
          location: location ?? {},
          latitude: location?['latitude'] ?? 0.0,
          longitude: location?['longitude'] ?? 0.0,
        );
        
        print('✅ [ALERT] Alert sent successfully to $_sosType');
      }
    } catch (e) {
      print('❌ [ALERT] Error sending emergency alert: $e');
    }
  }

  void _cancelSOS() {
    _vibrationTimer?.cancel();
    Vibration.cancel();
    EmergencyAudioService().stopEmergencyAlert();
    setState(() {
      _showSOSModal = false;
      _sosCount = 10;
    });
  }

  void _showLogoutModalDialog() {
    setState(() {
      _showLogoutModal = true;
    });
  }

  Widget _buildLogoutModal() {
    return Material(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _showLogoutModal = false;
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
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Log out of SERS?',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 9),
                const Text(
                  'You will need to login again to access SERS.',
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
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {
                            _showLogoutModal = false;
                          });
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: const Color(0xFFE63946),
                          side: const BorderSide(
                            color: Color(0xFFE63946),
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () async {
                          await _authService.logout();
                          setState(() {
                            _showLogoutModal = false;
                          });
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/welcome',
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE63946),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawer() {
    return Drawer(
      backgroundColor: const Color(0xFFF0F4FF),
      child: Column(
        children: [
          // Header Section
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
            padding: const EdgeInsets.fromLTRB(20, 50, 20, 26),
            child: Row(
              children: [
                // Avatar
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBFD7FF),
                    borderRadius: BorderRadius.circular(31),
                    border: Border.all(
                      color: Colors.white,
                      width: 2.5,
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '👤',
                      style: TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _isLoadingUser
                          ? const Text(
                              'Loading...',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              '${_userData?['firstName'] ?? 'User'} ${_userData?['lastName'] ?? ''}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                      const SizedBox(height: 4),
                      const SizedBox(height: 5),
                      Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFFE63946),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                        child: _isLoadingUser
                            ? const Text(
                                '--',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _userData?['bloodGroup'] ?? '--',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                // Close Button
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).pop();
                  },
                  child: const Text(
                    '✕',
                    style: TextStyle(
                      fontSize: 22,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Menu Items
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildMenuItem('👤', 'My Profile', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/profile');
                  }),
                  const SizedBox(height: 7),
                  _buildMenuItem('📞', 'Emergency Contacts', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/emergency-contacts');
                  }),
                  const SizedBox(height: 7),
                  _buildMenuItem('🔔', 'Notifications', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/notifications');
                  }),
                  const SizedBox(height: 7),
                  _buildMenuItem('🏥', 'Medical Information', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/medical-information');
                  }),
                  const SizedBox(height: 7),
                  _buildMenuItem('📁', 'Medical Reports', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/medical-reports');
                  }),
                  _buildMenuItem('❓', 'Help & About', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/help-about');
                  }),
                  const SizedBox(height: 7),
                  _buildMenuItem('⚙️', 'Settings', () {
                    Navigator.pop(context);
                    Navigator.pushNamed(context, '/settings');
                  }),
                  const SizedBox(height: 8),
                  // Logout Button
                  _buildLogoutButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(String icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 100),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Text(
              icon,
              style: const TextStyle(fontSize: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0A2463),
                ),
              ),
            ),
            const Text(
              '›',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFFA0AEC0),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: () {
        Navigator.of(context).pop();
        Future.delayed(const Duration(milliseconds: 300), () {
          _showLogoutModalDialog();
        });
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF5F5),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: const Color(0xFFFECACA),
            width: 1,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Text(
              '🚪',
              style: TextStyle(fontSize: 22),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Text(
                'Logout',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFE63946),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
