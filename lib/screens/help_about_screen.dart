import 'package:flutter/material.dart';

class HelpAboutScreen extends StatefulWidget {
  const HelpAboutScreen({super.key});

  @override
  State<HelpAboutScreen> createState() => _HelpAboutScreenState();
}

class _HelpAboutScreenState extends State<HelpAboutScreen> {
  final List<HelpItem> _helpItems = [
    HelpItem(
      title: '🆘 How SOS Works',
      body: 'SOS is an emergency feature that quickly alerts your selected contacts with your location and health information. When triggered:\n• Your emergency contacts receive an alert\n• Your live location is shared (if enabled)\n• Selected medical information is included\n\nPress and hold the SOS button for 1–3 seconds (adjustable in settings).',
    ),
    HelpItem(
      title: '📞 Contact Support',
      body: 'Email: support@sers.app\nReport a problem via in-app feedback below.\nResponse time: Usually within 24–48 hours.\n\nWe\'re here to help with any technical or usage issues.',
    ),
    HelpItem(
      title: '🧭 Quick Help Topics',
      body: '• Add or edit emergency contacts\n• Update medical information\n• Upload medical reports\n• Enable or disable SOS settings\n• Change privacy preferences\n\nTip: Most settings are optional and can be updated anytime.',
    ),
    HelpItem(
      title: '🔐 Privacy & Data Usage',
      body: 'Your data is kept private and secure. We only use your information when:\n• You trigger SOS\n• You choose to share data with contacts\n\nWhat may be shared during SOS: Name, phone, live location (if enabled), medical information (if filled), and selected reports (if allowed). You are always in control.',
    ),
    HelpItem(
      title: '🗑️ Data Control',
      body: 'You have full control over your data. You can:\n• Delete your account anytime\n• Remove all saved medical information\n• Delete emergency contacts\n• Remove uploaded reports\n\nOnce deleted, data cannot be recovered.',
    ),
    HelpItem(
      title: 'ℹ️ About SERS',
      body: 'SERS v1.0.0 – Smart Emergency Response System\n\nDesigned to help users during emergency situations by quickly sharing important information with trusted contacts.\n\nCore features: Emergency contact management · Medical information storage · Instant SOS alerts · Safe navigation assistance · AI-powered guidance',
    ),
    HelpItem(
      title: '⚠️ Disclaimer',
      body: 'This application is designed for assistance only and should not replace professional medical or emergency services. In serious emergencies, always contact local emergency services (112) immediately.',
    ),
    HelpItem(
      title: '💬 Feedback',
      isFeedback: true,
    ),
  ];

  final List<String> _feedbackTypes = ['🐞 Bug', '💡 Suggestion', '⚡ Improvement', '❓ Other'];
  String? _selectedFeedbackType;
  final _feedbackController = TextEditingController();
  int _rating = 0;
  bool _feedbackSubmitted = false;

  @override
  void dispose() {
    _feedbackController.dispose();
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
                  'Help & About',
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: List.generate(_helpItems.length, (index) {
                  return _buildAccordionItem(_helpItems[index], index);
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccordionItem(HelpItem item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFEDF2F7),
            width: 1,
          ),
        ),
      ),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 14),
        iconColor: const Color(0xFF0A2463),
        collapsedIconColor: const Color(0xFF0A2463),
        title: Text(
          item.title,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
            color: Color(0xFF0A2463),
          ),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: item.isFeedback
                ? _buildFeedbackForm(index)
                : Text(
                    item.body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF4A5568),
                      height: 1.75,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeedbackForm(int index) {
    if (_feedbackSubmitted) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Text(
          '✅ Thanks! Your feedback helps improve the app.',
          style: TextStyle(
            color: Color(0xFF38A169),
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Feedback Type Chips
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _feedbackTypes.map((type) {
            final isSelected = _selectedFeedbackType == type;
            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedFeedbackType = type;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: isSelected ? const Color(0xFFEBF2FF) : const Color(0xFFF7FAFC),
                  border: Border.all(
                    color: isSelected ? const Color(0xFF0A2463) : const Color(0xFFCBD5E0),
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  type,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? const Color(0xFF0A2463) : const Color(0xFF718096),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 10),
        // Feedback Message
        TextField(
          controller: _feedbackController,
          maxLines: null,
          minLines: 4,
          decoration: InputDecoration(
            hintText: 'Tell us what you think or report an issue…',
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
          ),
        ),
        const SizedBox(height: 10),
        // Rating
        const Text(
          'Rate your experience (optional)',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF718096),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: List.generate(5, (i) {
            return GestureDetector(
              onTap: () {
                setState(() {
                  _rating = i + 1;
                });
              },
              child: Text(
                '⭐',
                style: TextStyle(
                  fontSize: 24,
                  color: i < _rating ? Colors.white : Colors.white.withOpacity(0.3),
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 10),
        // Submit Button
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _submitFeedback,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE63946),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              'Send Feedback',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _submitFeedback() {
    setState(() {
      _feedbackSubmitted = true;
    });
  }
}

class HelpItem {
  final String title;
  final String body;
  final bool isFeedback;

  HelpItem({
    required this.title,
    this.body = '',
    this.isFeedback = false,
  });
}
