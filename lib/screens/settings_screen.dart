import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _sosDuration = 2;
  bool _autoCall = true;
  bool _countdown = true;
  bool _vibration = true;
  bool _siren = false;
  bool _shareLocation = true;
  bool _aiMedical = true;
  bool _aiReports = false;
  bool _aiContacts = true;
  bool _shareReportSOS = true;
  bool _appLock = true;
  bool _notifSOS = true;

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
                  'Settings',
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
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // SOS Settings
                  _buildSettingsCard(
                    title: '🚨 SOS Settings',
                    children: [
                      // Hold Duration
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Hold Duration',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0A2463),
                            ),
                          ),
                          Row(
                            children: [1, 2, 3].map((duration) {
                              final isSelected = _sosDuration == duration;
                              return GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _sosDuration = duration;
                                  });
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(left: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFE63946)
                                        : const Color(0xFFEBF2FF),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${duration}s',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF0A2463),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildToggleRow(
                        'Auto-call Emergency Number',
                        'Calls 112 automatically after alert',
                        _autoCall,
                        (value) => setState(() => _autoCall = value),
                      ),
                      _buildToggleRow(
                        '10s Countdown Screen',
                        'Shows countdown before sending',
                        _countdown,
                        (value) => setState(() => _countdown = value),
                      ),
                      _buildToggleRow(
                        'Vibration + Siren',
                        'Haptic + audio alert on send',
                        _vibration,
                        (value) => setState(() => _vibration = value),
                      ),
                      _buildToggleRow(
                        'Auto-share Location with SOS',
                        '',
                        _shareLocation,
                        (value) => setState(() => _shareLocation = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // AI Assistant
                  _buildSettingsCard(
                    title: '🤖 AI Assistant',
                    children: [
                      _buildToggleRow(
                        'AI can access Medical Info',
                        '',
                        _aiMedical,
                        (value) => setState(() => _aiMedical = value),
                      ),
                      _buildToggleRow(
                        'AI can access Reports',
                        '',
                        _aiReports,
                        (value) => setState(() => _aiReports = value),
                      ),
                      _buildToggleRow(
                        'AI can access Contacts',
                        '',
                        _aiContacts,
                        (value) => setState(() => _aiContacts = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Reports
                  _buildSettingsCard(
                    title: '📎 Reports',
                    children: [
                      _buildToggleRow(
                        'Share Reports during SOS',
                        '',
                        _shareReportSOS,
                        (value) => setState(() => _shareReportSOS = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Notifications
                  _buildSettingsCard(
                    title: '🔔 Notifications',
                    children: [
                      _buildToggleRow(
                        'SOS Alert Sound',
                        '',
                        _notifSOS,
                        (value) => setState(() => _notifSOS = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Security
                  _buildSettingsCard(
                    title: '🔐 Security',
                    children: [
                      _buildToggleRow(
                        'App Lock (Fingerprint / PIN)',
                        '',
                        _appLock,
                        (value) => setState(() => _appLock = value),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Emergency Numbers
                  _buildSettingsCard(
                    title: '📞 Emergency Numbers',
                    children: [
                      _buildEmergencyNumberRow('Police', '100'),
                      _buildEmergencyNumberRow('Ambulance', '108'),
                      _buildEmergencyNumberRow('Fire', '101'),
                      _buildEmergencyNumberRow('All-in-One', '112'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsCard({
    required String title,
    required List<Widget> children,
  }) {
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
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0A2463),
            ),
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _buildToggleRow(
    String label,
    String subtitle,
    bool value,
    Function(bool) onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0A2463),
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF718096),
                    ),
                  ),
              ],
            ),
          ),
          _buildToggle(value, onChanged),
        ],
      ),
    );
  }

  Widget _buildToggle(bool value, Function(bool) onChanged) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: 44,
        height: 24,
        decoration: BoxDecoration(
          color: value ? const Color(0xFFE63946) : const Color(0xFFCBD5E0),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Stack(
          children: [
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
          ],
        ),
      ),
    );
  }

  Widget _buildEmergencyNumberRow(String label, String number) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0A2463),
            ),
          ),
          Text(
            number,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: Color(0xFFE63946),
            ),
          ),
        ],
      ),
    );
  }
}
