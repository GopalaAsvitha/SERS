import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';
import '../services/auth_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final data = await _authService.getUserData(user.uid);
      if (mounted) {
        setState(() {
          _userData = data;
          _isLoading = false;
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Stack(
        children: [
          // Main Content
          Column(
            children: [
              // Header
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
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 32),
                child: Stack(
                  children: [
                    // Back Button
                    Positioned(
                      top: 0,
                      left: 0,
                      child: GestureDetector(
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
                    ),
                    // Avatar and Name
                    Center(
                      child: Column(
                        children: [
                          const SizedBox(height: 20),
                          // Avatar
                          SizedBox(
                            width: 82,
                            height: 82,
                            child: Stack(
                              children: [
                                Container(
                                  width: 82,
                                  height: 82,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFBFD7FF),
                                    borderRadius: BorderRadius.circular(41),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 3,
                                    ),
                                  ),
                                  child: _userData != null && _userData!['profileImage'] != null && _userData!['profileImage'].toString().isNotEmpty
                                      ? ClipRRect(
                                          borderRadius: BorderRadius.circular(41),
                                          child: Image.memory(
                                            base64Decode(_userData!['profileImage']),
                                            fit: BoxFit.cover,
                                            errorBuilder: (context, error, stackTrace) {
                                              return const Center(
                                                child: Text(
                                                  '👤',
                                                  style: TextStyle(fontSize: 36),
                                                ),
                                              );
                                            },
                                          ),
                                        )
                                      : const Center(
                                          child: Text(
                                            '👤',
                                            style: TextStyle(fontSize: 36),
                                          ),
                                        ),
                                ),
                                // Edit Button
                                Positioned(
                                  bottom: 0,
                                  right: 0,
                                  child: GestureDetector(
                                    onTap: () {
                                      // Navigate to edit profile
                                    },
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE63946),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 2,
                                      ),
                                      child: const Text(
                                        '✏️',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 13),
                          // Name
                          _isLoading
                              ? const Text(
                                  'Loading...',
                                  style: TextStyle(
                                    fontFamily: 'Raleway',
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  '${_userData?['firstName'] ?? 'User'} ${_userData?['lastName'] ?? ''}',
                                  style: const TextStyle(
                                    fontFamily: 'Raleway',
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                        ],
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
                      // Basic Details Card
                      _buildCard(
                        children: [
                          const Text(
                            'Basic Details',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFA0AEC0),
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _buildDetailRow('Full Name', '${_userData?['firstName'] ?? ''} ${_userData?['lastName'] ?? ''}'),
                          _buildDetailRow('Age', _calculateAge(_userData?['dateOfBirth'] ?? '').toString()),
                          _buildDetailRow('Gender', _userData?['gender'] ?? ''),
                          _buildDetailRow('Blood Group', _userData?['bloodGroup'] ?? ''),
                          _buildDetailRow('Phone', _userData?['phone'] ?? ''),
                          _buildDetailRow('Email', _userData?['email'] ?? ''),
                        ],
                      ),
                      const SizedBox(height: 13),
                      // Address Card
                      _buildCard(
                        children: [
                          const Text(
                            'Address',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFFA0AEC0),
                              letterSpacing: 0.1,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _userData?['address'] ?? 'No address provided',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF4A5568),
                              height: 1.7,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      // Edit Profile Button
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () async {
                            final result = await Navigator.pushNamed(context, '/edit-profile');
                            if (result != null && result is Map<String, dynamic>) {
                              await _loadUserData();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0A2463),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text(
                            '✏️ Edit Profile',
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
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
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
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFFE2E8F0).withOpacity(0.5),
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF718096),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0A2463),
            ),
          ),
        ],
      ),
    );
  }
}
