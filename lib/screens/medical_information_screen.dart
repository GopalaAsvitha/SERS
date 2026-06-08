import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';

class MedicalInformationScreen extends StatefulWidget {
  const MedicalInformationScreen({super.key});

  @override
  State<MedicalInformationScreen> createState() => _MedicalInformationScreenState();
}

class _MedicalInformationScreenState extends State<MedicalInformationScreen> {
  final _bloodController = TextEditingController();
  final _ageController = TextEditingController();
  final _dobController = TextEditingController();
  final _heightController = TextEditingController();
  final _weightController = TextEditingController();
  final _conditionsController = TextEditingController();
  final _medicationsController = TextEditingController();
  final _allergiesController = TextEditingController();
  final _notesController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _docNameController = TextEditingController();
  final _docPhoneController = TextEditingController();
  final _docClinicController = TextEditingController();
  final _docAddressController = TextEditingController();
  
  final AuthService _authService = AuthService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedBlood = '';
  bool _isSaved = false;
  bool _isLoading = true;

  final List<String> _bloodGroups = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

  @override
  void initState() {
    super.initState();
    _loadMedicalInfo();
  }

  Future<void> _loadMedicalInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        final doc = await _firestore.collection('medical_information').doc(user.uid).get();
        if (doc.exists) {
          final data = doc.data() as Map<String, dynamic>;
          if (mounted) {
            setState(() {
              _bloodController.text = data['bloodGroup'] ?? '';
              _ageController.text = data['age']?.toString() ?? '';
              _dobController.text = data['dateOfBirth'] ?? '';
              _heightController.text = data['height']?.toString() ?? '';
              _weightController.text = data['weight']?.toString() ?? '';
              _conditionsController.text = data['conditions'] ?? '';
              _medicationsController.text = data['medications'] ?? '';
              _allergiesController.text = data['allergies'] ?? '';
              _notesController.text = data['notes'] ?? '';
              _hospitalController.text = data['hospital'] ?? '';
              _docNameController.text = data['doctorName'] ?? '';
              _docPhoneController.text = data['doctorPhone'] ?? '';
              _docClinicController.text = data['doctorClinic'] ?? '';
              _docAddressController.text = data['doctorAddress'] ?? '';
              _selectedBlood = data['bloodGroup'] ?? '';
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
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _saveMedicalInfo() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      try {
        await _firestore.collection('medical_information').doc(user.uid).set({
          'userId': user.uid,
          'bloodGroup': _selectedBlood,
          'age': int.tryParse(_ageController.text) ?? 0,
          'dateOfBirth': _dobController.text,
          'height': double.tryParse(_heightController.text) ?? 0.0,
          'weight': double.tryParse(_weightController.text) ?? 0.0,
          'conditions': _conditionsController.text,
          'medications': _medicationsController.text,
          'allergies': _allergiesController.text,
          'notes': _notesController.text,
          'hospital': _hospitalController.text,
          'doctorName': _docNameController.text,
          'doctorPhone': _docPhoneController.text,
          'doctorClinic': _docClinicController.text,
          'doctorAddress': _docAddressController.text,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        
        if (mounted) {
          setState(() {
            _isSaved = true;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Medical information saved successfully')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _bloodController.dispose();
    _ageController.dispose();
    _dobController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _conditionsController.dispose();
    _medicationsController.dispose();
    _allergiesController.dispose();
    _notesController.dispose();
    _hospitalController.dispose();
    _docNameController.dispose();
    _docPhoneController.dispose();
    _docClinicController.dispose();
    _docAddressController.dispose();
    super.dispose();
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
                  'Medical Information',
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
            color: const Color(0xFFFFF8F0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: const Text(
              'ℹ️ Medical info is shared only during SOS emergencies to help responders.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF744210),
                height: 1.65,
              ),
            ),
          ),
          // Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Success Message
                  if (_isSaved)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0FFF4),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Text(
                        '✅ Medical info saved successfully!',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF276749),
                        ),
                      ),
                    ),
                  // Basic Medical Details Card
                  _buildCard(
                    children: [
                      const Text(
                        'Basic Medical Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0A2463),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Blood Group Dropdown
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFFCBD5E0),
                            width: 1.5,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _selectedBlood.isEmpty ? null : _selectedBlood,
                            isExpanded: true,
                            hint: const Text('Select blood group'),
                            items: _bloodGroups.map((String blood) {
                              return DropdownMenuItem<String>(
                                value: blood,
                                child: Text(blood),
                              );
                            }).toList(),
                            onChanged: (String? newValue) {
                              setState(() {
                                _selectedBlood = newValue!;
                              });
                            },
                            icon: const Icon(
                              Icons.keyboard_arrow_down,
                              color: Color(0xFF718096),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Age and DOB
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(_ageController, 'Age', keyboardType: TextInputType.number),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTextField(_dobController, 'DOB (DD/MM/YYYY)'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Height and Weight
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(_heightController, 'Height (cm)', keyboardType: TextInputType.number),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildTextField(_weightController, 'Weight (kg)', keyboardType: TextInputType.number),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Medical Details Card
                  _buildCard(
                    children: [
                      const Text(
                        'Medical Details',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0A2463),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildTextArea(_conditionsController, 'Medical conditions (e.g. diabetes, asthma, epilepsy)', minLines: 3),
                      const SizedBox(height: 10),
                      _buildTextArea(_medicationsController, 'Current medications (e.g. Metformin 500mg, inhaler)', minLines: 3),
                      const SizedBox(height: 10),
                      _buildTextArea(_allergiesController, 'Allergies (e.g. penicillin, peanuts, dust)', minLines: 3),
                      const SizedBox(height: 10),
                      _buildTextArea(_notesController, 'Emergency instructions (e.g. carries inhaler in left pocket, diabetic – may need sugar immediately)', minLines: 4),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Preferred Hospital & Doctor Card
                  _buildCard(
                    children: [
                      const Text(
                        'Preferred Hospital & Doctor',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0A2463),
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildTextField(_hospitalController, 'Preferred hospital name'),
                      const SizedBox(height: 10),
                      _buildTextField(_docNameController, "Doctor's name (optional)"),
                      const SizedBox(height: 10),
                      _buildTextField(_docPhoneController, "Doctor's contact number", keyboardType: TextInputType.phone),
                      const SizedBox(height: 10),
                      _buildTextField(_docClinicController, 'Clinic or hospital name'),
                      const SizedBox(height: 10),
                      _buildTextField(_docAddressController, 'Clinic address'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saveMedicalInfo,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFE63946),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        '💾 Save Medical Info',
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

  Widget _buildTextArea(TextEditingController controller, String hint, {int minLines = 3}) {
    return TextField(
      controller: controller,
      maxLines: null,
      minLines: minLines,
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

}
