import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vibration/vibration.dart';
import '../services/auth_service.dart';
import '../services/emergency_audio_service.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() => _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  List<Map<String, dynamic>> _contacts = [];
  bool _showAddContactModal = false;
  bool _showEditContactModal = false;
  bool _isLoading = true;
  
  // Add contact form
  final _addNameController = TextEditingController();
  final _addPhoneController = TextEditingController();
  bool _addAlertEnabled = true;
  
  // Edit contact form
  final _editNameController = TextEditingController();
  final _editPhoneController = TextEditingController();
  bool _editAlertEnabled = true;
  String? _editingContactId;

  // SOS state
  bool _showSOSModal = false;
  bool _showAlertSentModal = false;
  int _sosCount = 10;
  Timer? _vibrationTimer;
  String? _sosContactName;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final snapshot = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('emergencyContacts')
            .get();
        
        if (mounted) {
          setState(() {
            _contacts = snapshot.docs.map((doc) {
              final data = doc.data();
              data['id'] = doc.id;
              return data;
            }).toList();
            _isLoading = false;
          });
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _addContact() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('emergencyContacts')
            .add({
          'name': _addNameController.text.trim(),
          'phone': _addPhoneController.text.trim(),
          'alertEnabled': _addAlertEnabled,
          'createdAt': FieldValue.serverTimestamp(),
        });
        
        _addNameController.clear();
        _addPhoneController.clear();
        _addAlertEnabled = true;
        
        setState(() {
          _showAddContactModal = false;
        });
        
        await _loadContacts();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error adding contact: $e')),
        );
      }
    }
  }

  Future<void> _updateContact(String contactId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('emergencyContacts')
            .doc(contactId)
            .update({
          'name': _editNameController.text.trim(),
          'phone': _editPhoneController.text.trim(),
          'alertEnabled': _editAlertEnabled,
        });
        
        _editNameController.clear();
        _editPhoneController.clear();
        _editAlertEnabled = true;
        _editingContactId = null;
        
        setState(() {
          _showEditContactModal = false;
        });
        
        await _loadContacts();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating contact: $e')),
        );
      }
    }
  }

  Future<void> _deleteContact(String contactId) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('emergencyContacts')
            .doc(contactId)
            .delete();
        await _loadContacts();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting contact: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _addNameController.dispose();
    _addPhoneController.dispose();
    _editNameController.dispose();
    _editPhoneController.dispose();
    _vibrationTimer?.cancel();
    super.dispose();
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
                      'Emergency Contacts',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              // Info Banner
              Container(
                color: const Color(0xFFEBF2FF),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: const Text(
                  '🔔 Enabled contacts will receive SOS alerts automatically.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF0A2463),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              // Contacts List
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Contact Cards
                            ..._contacts.map((contact) => _buildContactCard(contact)).toList(),
                            const SizedBox(height: 10),
                            // Add Contact Button
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  _showAddContactModal = true;
                                });
                              },
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(
                              color: const Color(0xFFCBD5E0),
                              width: 2,
                              style: BorderStyle.solid,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: const Center(
                            child: Text(
                              '+ Add Emergency Contact',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF718096),
                              ),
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
          // Add Contact Modal
          if (_showAddContactModal) _buildAddContactModal(),
          // Edit Contact Modal
          if (_showEditContactModal) _buildEditContactModal(),
          // SOS Modal
          if (_showSOSModal) _buildSOSModal(),
          // Alert Sent Modal
          if (_showAlertSentModal) _buildAlertSentModal(),
        ],
      ),
    );
  }

  Widget _buildContactCard(Map<String, dynamic> contact) {
    final alertEnabled = contact['alertEnabled'] as bool? ?? true;
    
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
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
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFEBF2FF),
              borderRadius: BorderRadius.circular(23),
            ),
            child: const Center(
              child: Text(
                '👤',
                style: TextStyle(fontSize: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Contact Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  contact['name'] as String,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  contact['phone'] as String,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF718096),
                  ),
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                ),
                const SizedBox(height: 2),
                Text(
                  alertEnabled ? '🔔 SOS alerts ON' : '🔕 SOS alerts OFF',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: alertEnabled ? const Color(0xFF38A169) : const Color(0xFFA0AEC0),
                  ),
                ),
              ],
            ),
          ),
          // Action Buttons
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  _openEditContact(contact['id'] as String);
                },
                child: const Text(
                  '✏️',
                  style: TextStyle(fontSize: 20),
                ),
              ),
              const SizedBox(width: 9),
              GestureDetector(
                onTap: () {
                  _triggerSOS(contact['name'] as String);
                },
                child: const Text(
                  '🚨',
                  style: TextStyle(
                    fontSize: 22,
                    color: Color(0xFFE63946),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              GestureDetector(
                onTap: () {
                  _deleteContact(contact['id'] as String);
                },
                child: const Text(
                  '✕',
                  style: TextStyle(
                    fontSize: 15,
                    color: Color(0xFFCBD5E0),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAddContactModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _showAddContactModal = false;
              });
            },
            child: Container(
              color: Colors.transparent,
              height: MediaQuery.of(context).size.height * 0.15,
            ),
          ),
          Container(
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
                const Text(
                  'Add Emergency Contact',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                ),
                const SizedBox(height: 14),
                Column(
                  children: [
                    _buildTextField(_addNameController, 'Contact name'),
                    const SizedBox(height: 10),
                    _buildTextField(_addPhoneController, 'Phone number', keyboardType: TextInputType.phone),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildToggle(_addAlertEnabled, (value) {
                          setState(() {
                            _addAlertEnabled = value!;
                          });
                        }),
                        const SizedBox(width: 10),
                        const Text(
                          'Send SOS alerts to this contact',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A2463),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _addContact,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE63946),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Add Contact',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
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

  Widget _buildEditContactModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              setState(() {
                _showEditContactModal = false;
              });
            },
            child: Container(
              color: Colors.transparent,
              height: MediaQuery.of(context).size.height * 0.15,
            ),
          ),
          Container(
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
                const Text(
                  'Edit Contact',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                ),
                const SizedBox(height: 14),
                Column(
                  children: [
                    _buildTextField(_editNameController, 'Contact name'),
                    const SizedBox(height: 10),
                    _buildTextField(_editPhoneController, 'Phone number', keyboardType: TextInputType.phone),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _buildToggle(_editAlertEnabled, (value) {
                          setState(() {
                            _editAlertEnabled = value!;
                          });
                        }),
                        const SizedBox(width: 10),
                        const Text(
                          'Send SOS alerts',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0A2463),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _editingContactId != null ? () => _updateContact(_editingContactId!) : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE63946),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Save Changes',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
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

  Widget _buildTextField(TextEditingController controller, String hint, {TextInputType? keyboardType}) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFCBD5E0),
            width: 1.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFFCBD5E0),
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: Color(0xFF0A2463),
            width: 1.5,
          ),
        ),
        hintStyle: const TextStyle(
          color: Color(0xFF1A202C),
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildToggle(bool value, ValueChanged<bool?> onChanged) {
    return SizedBox(
      width: 44,
      height: 24,
      child: Stack(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            decoration: BoxDecoration(
              color: value ? const Color(0xFFE63946) : const Color(0xFFCBD5E0),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 300),
            left: value ? 20 : 3,
            top: 3,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          GestureDetector(
            onTap: () {
              onChanged(!value);
            },
            child: Container(
              color: Colors.transparent,
              width: 44,
              height: 24,
            ),
          ),
        ],
      ),
    );
  }


  void _openEditContact(String id) {
    final contact = _contacts.firstWhere((c) => c['id'] == id);
    setState(() {
      _editingContactId = id;
      _editNameController.text = contact['name'] as String;
      _editPhoneController.text = contact['phone'] as String;
      _editAlertEnabled = contact['alertEnabled'] as bool;
      _showEditContactModal = true;
    });
  }

  Future<void> _makeCall(String phone) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(launchUri)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch phone')),
      );
    }
  }

  Future<void> _sendSMS(String phone) async {
    final Uri launchUri = Uri(scheme: 'sms', path: phone);
    if (!await launchUrl(launchUri)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not launch SMS')),
      );
    }
  }

  void _triggerSOS(String name) {
    setState(() {
      _sosContactName = name;
      _showSOSModal = true;
      _sosCount = 10;
    });
    
    _startContinuousVibration();
    _startSOSTimer();
  }

  void _startContinuousVibration() async {
    _vibrationTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      Vibration.vibrate(duration: 200);
      _playSOSRingtone();
    });
  }

  void _playSOSRingtone() async {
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
          setState(() {
            _showSOSModal = false;
            _showAlertSentModal = true;
          });
        }
      }
    });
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

  Widget _buildSOSModal() {
    return Material(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: _cancelSOS,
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
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF5F5),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: Center(
                    child: Text(
                      '🚨',
                      style: TextStyle(fontSize: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sending SOS to $_sosContactName',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Cancel within $_sosCount seconds',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _cancelSOS,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF38A169),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'Cancel SOS',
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

  Widget _buildAlertSentModal() {
    return Material(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: () {
              EmergencyAudioService().stopEmergencyAlert();
              setState(() {
                _showAlertSentModal = false;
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
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FFF4),
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Center(
                    child: Text(
                      '✅',
                      style: TextStyle(fontSize: 40),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'SOS Alert Sent!',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Emergency alert sent to $_sosContactName',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xFF718096),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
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
}
