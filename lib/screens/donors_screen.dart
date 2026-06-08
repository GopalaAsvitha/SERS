import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../data/dummy_donors.dart';
import 'donor_chat_screen.dart';
import '../services/auth_service.dart';
// TODO: Replace with Firebase donor data when donor integration is complete

class DonorsScreen extends StatefulWidget {
  const DonorsScreen({super.key});

  @override
  State<DonorsScreen> createState() => _DonorsScreenState();
}

class _DonorsScreenState extends State<DonorsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showRegistrationModal = false;
  final AuthService _authService = AuthService();

  // Use dummy donors data
  final List<Map<String, dynamic>> _donors = dummyDonors.map((d) => d.toMap()).toList();

  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  // Blood request state
  String? _activeRequestBloodGroup;
  String? _activeRequestPatientName;
  String? _activeRequestHospital;
  String? _activeRequestContact;
  bool _isRequestActive = false;
  String? _acceptedDonorName;

  // Selected blood group for viewing donors
  String? _selectedBloodGroupForView;

  // Registered donor state
  bool _isUserRegisteredAsDonor = false;
  Map<String, dynamic>? _registeredDonorData;

  // Registration form controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _selectedBloodGroup = '';
  bool _isAvailable = true;

  List<Map<String, dynamic>> get _filteredDonors {
    if (_searchQuery.isEmpty) return _donors;
    return _donors.where((donor) =>
        donor['name'].toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
        donor['blood'].toString().toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  // Group donors by blood type
  Map<String, List<Map<String, dynamic>>> get _groupedDonors {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final group in _bloodGroups) {
      grouped[group] = [];
    }
    for (final donor in _filteredDonors) {
      final bloodGroup = donor['blood'].toString();
      if (grouped.containsKey(bloodGroup)) {
        grouped[bloodGroup]!.add(donor);
      }
    }
    return grouped;
  }

  // Notification dialog controllers
  final TextEditingController _patientNameController = TextEditingController();
  final TextEditingController _hospitalController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _messageController = TextEditingController();
  bool _showNotifyDialog = false;
  String? _selectedBloodGroupForNotify;

  void _toggleRegistrationModal() {
    setState(() {
      _showRegistrationModal = !_showRegistrationModal;
    });
  }

  void _registerDonor() {
    if (_nameController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _selectedBloodGroup.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check for duplicate donor by phone number
    final isDuplicate = _donors.any((donor) => 
        donor['phone'] == _phoneController.text.trim()
    );

    if (isDuplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A donor with this phone number already exists'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Add user to donor list
    final newDonor = {
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': _nameController.text,
      'blood': _selectedBloodGroup,
      'dist': '0.0 km',
      'avail': _isAvailable,
      'phone': _phoneController.text,
      'location': 'Your Location',
      'avatar': '👤',
    };

    setState(() {
      _donors.add(newDonor);
      _isUserRegisteredAsDonor = true;
      _registeredDonorData = newDonor;
    });

    _toggleRegistrationModal();
    _clearRegistrationForm();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Successfully registered as donor!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showUnregisterConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Unregister as Donor',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: Color(0xFF0A2463),
          ),
        ),
        content: const Text(
          'Are you sure you want to unregister as a donor? You will be removed from the donor list.',
          style: TextStyle(color: Color(0xFF718096)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: Color(0xFF718096),
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _unregisterDonor();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE63946),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Unregister',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  void _unregisterDonor() {
    if (_registeredDonorData != null) {
      setState(() {
        _donors.removeWhere((donor) => donor['name'] == _registeredDonorData!['name']);
        _isUserRegisteredAsDonor = false;
        _registeredDonorData = null;
      });
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Successfully unregistered as donor'),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _clearRegistrationForm() {
    _nameController.clear();
    _phoneController.clear();
    setState(() {
      _selectedBloodGroup = '';
      _isAvailable = true;
    });
  }

  void _showNotifyDialogForGroup(String bloodGroup) {
    setState(() {
      _selectedBloodGroupForNotify = bloodGroup;
      _showNotifyDialog = true;
    });
  }

  void _selectBloodGroup(String bloodGroup) {
    setState(() {
      _selectedBloodGroupForView = bloodGroup;
    });
  }

  void _goBackToSelection() {
    setState(() {
      _selectedBloodGroupForView = null;
    });
  }

  void _hideNotifyDialog() {
    setState(() {
      _showNotifyDialog = false;
      _selectedBloodGroupForNotify = null;
    });
    _clearNotifyForm();
  }

  void _clearNotifyForm() {
    _patientNameController.clear();
    _hospitalController.clear();
    _contactController.clear();
    _messageController.clear();
  }

  void _sendNotification() {
    if (_patientNameController.text.isEmpty ||
        _hospitalController.text.isEmpty ||
        _contactController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill all required fields'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isRequestActive = true;
      _activeRequestBloodGroup = _selectedBloodGroupForNotify;
      _activeRequestPatientName = _patientNameController.text;
      _activeRequestHospital = _hospitalController.text;
      _activeRequestContact = _contactController.text;
      _acceptedDonorName = null;
    });

    _hideNotifyDialog();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Notification sent to all ${_selectedBloodGroupForNotify} donors'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _cancelRequest() async {
    try {
      // Cancel the active blood request in Firestore
      if (_activeRequestBloodGroup != null) {
        // Get the user's blood requests to find the active one
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final userRequests = await _authService.getUserBloodRequests(user.uid);
          final activeRequest = userRequests.firstWhere(
            (req) => req['bloodGroup'] == _activeRequestBloodGroup && req['status'] == 'active',
            orElse: () => {},
          );
          
          if (activeRequest.isNotEmpty && activeRequest['id'] != null) {
            await _authService.cancelBloodRequest(activeRequest['id']);
          }
        }
      }

      setState(() {
        _isRequestActive = false;
        _activeRequestBloodGroup = null;
        _activeRequestPatientName = null;
        _activeRequestHospital = null;
        _activeRequestContact = null;
        _acceptedDonorName = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Blood request cancelled successfully'),
          backgroundColor: Colors.orange,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      print('Error cancelling blood request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to cancel request'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _acceptDonor(String donorName) {
    setState(() {
      _acceptedDonorName = donorName;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$donorName has accepted your request'),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _notifyAllDonors(String bloodGroup) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _selectedBloodGroupForNotify = bloodGroup;
      _showNotifyDialog = true;
    });
  }

  Future<void> _sendBloodRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _selectedBloodGroupForNotify == null) return;

    final userData = await _authService.getUserData(user.uid);
    if (userData == null) return;

    try {
      await _authService.createBloodRequest(
        requesterUid: user.uid,
        requesterName: '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}',
        requesterPhone: userData['phone'] ?? '',
        patientName: _patientNameController.text.trim(),
        bloodGroup: _selectedBloodGroupForNotify!,
        hospitalAddress: _hospitalController.text.trim(),
      );

      setState(() {
        _showNotifyDialog = false;
        _isRequestActive = true;
        _activeRequestBloodGroup = _selectedBloodGroupForNotify;
        _activeRequestPatientName = _patientNameController.text.trim();
        _activeRequestHospital = _hospitalController.text.trim();
      });

      _clearNotifyForm();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Blood request sent successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      print('Error sending blood request: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send blood request'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _patientNameController.dispose();
    _hospitalController.dispose();
    _contactController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F4FF),
        elevation: 0,
        title: const Text(
          'Blood Donors',
          style: TextStyle(
            fontFamily: 'Raleway',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0A2463),
          ),
        ),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'View available donors or register yourself to help others.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF718096),
                  ),
                ),
                const SizedBox(height: 12),
                // Search bar
                TextField(
                  controller: _searchController,
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search blood group (e.g. A+, O-, B+)',
                    prefixIcon: const Icon(Icons.search, color: Color(0xFF718096)),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF0A2463)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
                const SizedBox(height: 12),
                // Register button or registered donor status card
                if (!_isUserRegisteredAsDonor)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _toggleRegistrationModal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0A2463),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        '+ Register as Donor',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  _buildRegisteredDonorCard(),
                const SizedBox(height: 16),
                // Active Request Banner
                if (_isRequestActive)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFE63946).withOpacity(0.1),
                          const Color(0xFFE63946).withOpacity(0.05),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: const Color(0xFFE63946).withOpacity(0.3),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE63946).withOpacity(0.2),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE63946),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                '🩸',
                                style: TextStyle(fontSize: 20),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Active Blood Request',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w900,
                                      color: Color(0xFFE63946),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${_activeRequestBloodGroup} Blood Needed',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF0A2463),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.7),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildInfoRow('Patient', _activeRequestPatientName ?? ''),
                              const SizedBox(height: 6),
                              _buildInfoRow('Hospital', _activeRequestHospital ?? ''),
                              const SizedBox(height: 6),
                              _buildInfoRow('Contact', _activeRequestContact ?? ''),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _cancelRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: const Text(
                              'Cancel Request',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                // Blood group selection or donor list
                Expanded(
                  child: _selectedBloodGroupForView == null
                      ? _buildBloodGroupSelection()
                      : _buildDonorListForGroup(_selectedBloodGroupForView!),
                ),
              ],
            ),
          ),
          // Registration modal
          if (_showRegistrationModal)
            _buildRegistrationModal(),
          // Notification dialog
          if (_showNotifyDialog)
            _buildNotifyDialog(),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 70,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF718096),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF0A2463),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisteredDonorCard() {
    if (_registeredDonorData == null) return const SizedBox.shrink();
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0A2463).withOpacity(0.05),
            const Color(0xFF0A2463).withOpacity(0.02),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF0A2463).withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0A2463).withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2463).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Center(
                  child: Text(
                    _registeredDonorData!['avatar'] ?? '👤',
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          _registeredDonorData!['name'],
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0A2463),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF38A169),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            '✓ Donor',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE63946),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            _registeredDonorData!['blood'],
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _registeredDonorData!['avail'] ? '🟢 Available' : '⚪ Unavailable',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: _registeredDonorData!['avail'] 
                                ? const Color(0xFF38A169)
                                : const Color(0xFFA0AEC0),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.phone, size: 14, color: Color(0xFF718096)),
              const SizedBox(width: 6),
              Text(
                _registeredDonorData!['phone'] ?? '',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF718096),
                ),
              ),
              const SizedBox(width: 16),
              const Icon(Icons.location_on, size: 14, color: Color(0xFF718096)),
              const SizedBox(width: 6),
              Text(
                _registeredDonorData!['location'] ?? '',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF718096),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _showUnregisterConfirmation,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFE63946),
                side: const BorderSide(color: Color(0xFFE63946)),
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Unregister',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBloodGroupSelection() {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.3,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: _bloodGroups.length,
      padding: EdgeInsets.zero,
      itemBuilder: (context, index) {
        final bloodGroup = _bloodGroups[index];
        final groupDonors = _donors.where((d) => d['blood'] == bloodGroup).toList();
        final isSelected = _selectedBloodGroupForView == bloodGroup;
        
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _selectBloodGroup(bloodGroup),
              borderRadius: BorderRadius.circular(20),
              splashColor: const Color(0xFFE63946).withOpacity(0.2),
              highlightColor: const Color(0xFFE63946).withOpacity(0.1),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isSelected
                        ? [
                            const Color(0xFFE63946),
                            const Color(0xFFD62839),
                          ]
                        : [
                            Colors.white,
                            const Color(0xFFF8FAFC),
                          ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFFE63946)
                        : const Color(0xFFE63946).withOpacity(0.2),
                    width: isSelected ? 2.5 : 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: const Color(0xFFE63946).withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color: const Color(0xFFE63946).withOpacity(0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isSelected
                                ? [
                                    Colors.white.withOpacity(0.3),
                                    Colors.white.withOpacity(0.1),
                                  ]
                                : [
                                    const Color(0xFFE63946).withOpacity(0.15),
                                    const Color(0xFFE63946).withOpacity(0.05),
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.3),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            '🩸',
                            style: TextStyle(
                              fontSize: 26,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bloodGroup,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: isSelected ? Colors.white : const Color(0xFF0A2463),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Colors.white.withOpacity(0.25)
                            : const Color(0xFFE63946).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${groupDonors.length} Donor${groupDonors.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: isSelected ? Colors.white : const Color(0xFFE63946),
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Notify All button
                    GestureDetector(
                      onTap: () => _notifyAllDonors(bloodGroup),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Colors.white.withOpacity(0.3)
                              : const Color(0xFF0A2463).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white.withOpacity(0.5)
                                : const Color(0xFF0A2463).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Notify All',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : const Color(0xFF0A2463),
                            letterSpacing: 0.3,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDonorListForGroup(String bloodGroup) {
    final groupDonors = _donors.where((d) => d['blood'] == bloodGroup).toList();
    
    return Column(
      children: [
        // Header with back button
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton(
                onPressed: _goBackToSelection,
                icon: const Icon(Icons.arrow_back, color: Color(0xFF0A2463)),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE63946).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  '🩸',
                  style: TextStyle(fontSize: 18),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '$bloodGroup Donors',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0A2463),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF0A2463),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${groupDonors.length}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Donor list
        Expanded(
          child: ListView.builder(
            itemCount: groupDonors.length,
            itemBuilder: (context, index) {
              final donor = groupDonors[index];
              final isNotified = _isRequestActive && _activeRequestBloodGroup == bloodGroup;
              final isAccepted = _acceptedDonorName == donor['name'];
              
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isAccepted 
                        ? const Color(0xFF38A169)
                        : isNotified
                            ? const Color(0xFFE63946).withOpacity(0.5)
                            : const Color(0xFFE2E8F0),
                    width: isAccepted || isNotified ? 2 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      // Avatar
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: isAccepted
                              ? const Color(0xFF38A169).withOpacity(0.1)
                              : const Color(0xFFEBF2FF),
                          borderRadius: BorderRadius.circular(23),
                        ),
                        child: Center(
                          child: Text(
                            donor['avatar'] ?? '👤',
                            style: const TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Donor info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  donor['name'],
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0A2463),
                                  ),
                                ),
                                if (isAccepted) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF38A169),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      '✓ Accepted',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            if (isNotified && !isAccepted)
                              Container(
                                margin: const EdgeInsets.only(top: 4),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE63946).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  '📬 Request Sent',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFFE63946),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Right side info
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          // Blood group badge
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE63946),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              donor['blood'],
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          // Action icons
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                onTap: () {
                                  // Phone call functionality
                                },
                                child: const Text(
                                  '📞',
                                  style: TextStyle(fontSize: 18),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => DonorChatScreen(
                                        donorId: donor['id']?.toString() ?? '',
                                        donorName: donor['name']?.toString() ?? 'Unknown',
                                        donorBloodGroup: donor['blood']?.toString() ?? '',
                                      ),
                                    ),
                                  );
                                },
                                child: const Text(
                                  '💬',
                                  style: TextStyle(fontSize: 18),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNotifyDialog() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.9,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(24),
              topRight: Radius.circular(24),
            ),
          ),
          child: SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE63946).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        '🩸',
                        style: TextStyle(fontSize: 22),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Notify $_selectedBloodGroupForNotify Donors',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0A2463),
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Send blood request to all available donors',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF718096),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _hideNotifyDialog,
                      icon: const Icon(Icons.close, color: Color(0xFF718096)),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                // Patient Name field
                TextField(
                  controller: _patientNameController,
                  decoration: InputDecoration(
                    labelText: 'Patient Name *',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF718096),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE63946)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                // Hospital field
                TextField(
                  controller: _hospitalController,
                  decoration: InputDecoration(
                    labelText: 'Hospital Address *',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF718096),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE63946)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                // Contact field
                TextField(
                  controller: _contactController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Contact Number *',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF718096),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE63946)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
                const SizedBox(height: 12),
                // Optional message field
                TextField(
                  controller: _messageController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Optional Message',
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF718096),
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE63946)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  ),
                ),
                const SizedBox(height: 20),
                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _hideNotifyDialog,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF718096),
                          side: const BorderSide(color: Color(0xFFE2E8F0)),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _sendBloodRequest,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFE63946),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Notify All',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegistrationModal() {
    return Container(
      color: Colors.black.withOpacity(0.55),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          GestureDetector(
            onTap: _toggleRegistrationModal,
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
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(context).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Register as Donor',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0A2463),
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: _toggleRegistrationModal,
                        icon: const Icon(Icons.close, color: Color(0xFF718096)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                // Name field
                TextField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    hintText: 'Full name',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0A2463)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 10),
                // Phone field
                TextField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: 'Phone number',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0A2463)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                ),
                const SizedBox(height: 10),
                // Blood group dropdown
                DropdownButtonFormField<String>(
                  value: _selectedBloodGroup.isEmpty ? null : _selectedBloodGroup,
                  decoration: InputDecoration(
                    hintText: 'Select Blood Group',
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: Color(0xFF0A2463)),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  ),
                  items: _bloodGroups.map((group) {
                    return DropdownMenuItem<String>(
                      value: group,
                      child: Text(group),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedBloodGroup = value!;
                    });
                  },
                ),
                const SizedBox(height: 10),
                // Availability toggle
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isAvailable = !_isAvailable;
                        });
                      },
                      child: Container(
                        width: 44,
                        height: 24,
                        decoration: BoxDecoration(
                          color: _isAvailable ? const Color(0xFFE63946) : const Color(0xFFCBD5E0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Align(
                            alignment: _isAvailable ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              width: 18,
                              height: 18,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(50),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'Available to donate',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0A2463),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Register button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _registerDonor,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE63946),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Register',
                      style: TextStyle(
                        fontSize: 14,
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
    );
  }
}
