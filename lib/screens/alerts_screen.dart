import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/emergency_audio_service.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _showHelplines = false;

  final List<List<String>> _helplines = [
    ['All-in-One Emergency', '112'],
    ['Police Helpline', '100'],
    ['Ambulance Service', '108'],
    ['Cyber Crime', '1930'],
    ['Narcotics (MANAS)', '1933'],
    ['Consumer Helpline', '1915'],
    ['LPG Leak', '1906'],
    ['Relief Commissioner', '1070'],
    ['NDRF', '011-24363260'],
  ];

  final List<Map<String, dynamic>> _quickActions = [
    {
      'icon': '🚑',
      'label': 'Ambulance',
      'number': '108',
      'bgColor': const Color(0xFFFFF5F5),
      'textColor': const Color(0xFFC1121F),
    },
    {
      'icon': '🔥',
      'label': 'Fire',
      'number': '101',
      'bgColor': const Color(0xFFFFF8F0),
      'textColor': const Color(0xFFDC2626),
    },
    {
      'icon': '👮',
      'label': 'Police',
      'number': '100',
      'bgColor': const Color(0xFFEBF2FF),
      'textColor': const Color(0xFF0A2463),
    },
    {
      'icon': '🛡️',
      'label': 'Women\nSafety',
      'number': '1091',
      'bgColor': const Color(0xFFFFF0F8),
      'textColor': const Color(0xFFB91C1C),
    },
  ];

  Future<void> _makePhoneCall(String phoneNumber) async {
  final Uri launchUri = Uri(
    scheme: 'tel',
    path: phoneNumber,
  );

  if (await canLaunchUrl(launchUri)) {
    await launchUrl(
      launchUri,
      mode: LaunchMode.externalApplication,
    );
  } else {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not launch $launchUri'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

  void _toggleHelplines() {
    setState(() {
      _showHelplines = !_showHelplines;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF0F4FF),
        elevation: 0,
        title: const Text(
          'Emergency Services',
          style: TextStyle(
            fontFamily: 'Raleway',
            fontSize: 22,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0A2463),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Access emergency services quickly. Tap any number to call instantly.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF718096),
                    height: 1.7,
                  ),
                ),
            const SizedBox(height: 12),
            // Emergency Helplines Card
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Header with toggle
                    InkWell(
                      onTap: _toggleHelplines,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '📞 All Emergency Helplines',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0A2463),
                              ),
                            ),
                            Icon(
                              _showHelplines ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              color: Color(0xFF0A2463),
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Expandable helplines list
                    if (_showHelplines) ...[
                      const SizedBox(height: 12),
                      ..._helplines.map((helpline) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Container(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: Color(0xFFE2E8F0),
                                width: 0.5,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    helpline[0],
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF4A5568),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      helpline[1],
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0A2463),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    InkWell(
                                      onTap: () => _makePhoneCall(helpline[1]),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: Color(0xFFE63946),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Text(
                                          '📞',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: Colors.white,
                                            decoration: TextDecoration.none,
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
                      )).toList(),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Quick Actions Section
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0A2463),
              ),
            ),
            const SizedBox(height: 12),
            // Quick Action Buttons Grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemCount: _quickActions.length,
              itemBuilder: (context, index) {
                final action = _quickActions[index];
                return InkWell(
                  onTap: () => _makePhoneCall(action['number']),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    decoration: BoxDecoration(
                      color: action['bgColor'],
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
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
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            action['icon'],
                            style: const TextStyle(fontSize: 28),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            action['label'],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: action['textColor'],
                              height: 1.3,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            action['number'],
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: action['textColor'],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
