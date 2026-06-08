import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../services/emotion_detection_service.dart';
import '../services/auth_service.dart';
import '../services/location_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;
  final bool isEmergency;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    this.isEmergency = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  final EmotionDetectionService _emotionDetection = EmotionDetectionService();
  final AuthService _authService = AuthService();
  final LocationService _locationService = LocationService();
  
  late final GenerativeModel _model;
  final List<Content> _chatHistory = [];
  String? _selectedModel;
  
  // Replace with your actual Gemini API key
  static const String _apiKey = 'AIzaSyAjQbHU0fDTyKkC2E0deNKrjLDUR6lbziE';

  final List<String> _quickChips = [
    'What to do in an emergency?',
    'Nearest hospital',
    'How does SOS work?',
    'Play a riddle 🎯',
    'Suggest a calming song 🎵',
    'Explain my symptoms',
  ];

  @override
  void initState() {
    super.initState();
    _listAvailableModels();
    _addInitialMessage();
  }

  Future<void> _listAvailableModels() async {
    debugPrint('🔍 Flutter version: 3.41.9');
    debugPrint('🔍 Dart version: 3.11.5');
    debugPrint('🔍 google_generative_ai package version: ^0.4.7');
    debugPrint('🔍 Listing available Gemini models...');
    
    try {
      final response = await http.get(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models?key=$_apiKey'),
      );
      
      debugPrint('📊 API Response Status: ${response.statusCode}');
      debugPrint('📊 API Response Body: ${response.body}');
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final models = data['models'] as List;
        
        debugPrint('✅ Available models:');
        for (var model in models) {
          final name = model['name'];
          final displayName = model['displayName'];
          final description = model['description'];
          final supportedMethods = model['supportedGenerationMethods'] as List;
          
          debugPrint('  - Name: $name');
          debugPrint('    Display Name: $displayName');
          debugPrint('    Description: $description');
          debugPrint('    Supported Methods: $supportedMethods');
          
          // Select first model that supports generateContent
          if (_selectedModel == null && supportedMethods.contains('generateContent')) {
            _selectedModel = name;
            debugPrint('✅ Selected model: $_selectedModel');
          }
        }
        
        if (_selectedModel != null) {
          _initializeGemini(_selectedModel!);
        } else {
          debugPrint('❌ No model found that supports generateContent');
        }
      } else {
        debugPrint('❌ Error listing models: ${response.statusCode}');
        debugPrint('❌ Response body: ${response.body}');
      }
    } catch (e) {
      debugPrint('❌ Error calling Gemini API: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
    }
  }

  void _initializeGemini(String modelName) {
    debugPrint('🔍 Initializing Gemini with model: $modelName');
    debugPrint('🔑 API Key: ${_apiKey.isNotEmpty ? "Present (${_apiKey.length} chars)" : "MISSING"}');
    
    if (_apiKey == 'YOUR_GEMINI_API_KEY_HERE' || _apiKey.isEmpty) {
      debugPrint('❌ Gemini API key not configured');
      return;
    }
    
    try {
      _model = GenerativeModel(
        model: modelName,
        apiKey: _apiKey,
      );
      debugPrint('✅ Gemini model initialized successfully with model: $modelName');
    } catch (e) {
      debugPrint('❌ Error initializing Gemini: $e');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
    }
  }

  void _addInitialMessage() {
    _addMessage(
      "Hi! I'm SERA, your AI assistant 🤖\n\nI can help with emergencies, health questions, app guidance, or just a friendly chat. How can I help you today?",
      false,
    );
  }

  void _addMessage(String text, bool isUser, {bool isEmergency = false}) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: isUser,
        isEmergency: isEmergency,
      ));
    });
    
    // Auto-scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSendMessage(String message) async {
    if (message.trim().isEmpty) return;

    _addMessage(message, true);
    _messageController.clear();

    // Check for emergency keywords locally for immediate response
    if (_isEmergencyMessage(message)) {
      setState(() => _isTyping = true);
      await Future.delayed(const Duration(milliseconds: 800));
      setState(() => _isTyping = false);
      _addMessage(
        '🚨 EMERGENCY DETECTED!\n\n1. Stay calm and stay still\n2. Call 108 (Ambulance) immediately\n3. Tell someone near you\n4. DO NOT drive yourself\n\nPress the SOS button now to alert your emergency contacts!',
        false,
        isEmergency: true,
      );
      HapticFeedback.heavyImpact();
      return;
    }

    // Check for emotional distress
    final isEmotionallyDistressed = _emotionDetection.detectEmotionalDistress(message);
    
    // Generate AI response using Gemini
    setState(() => _isTyping = true);
    String response;
    
    if (isEmotionallyDistressed) {
      // Use supportive response for emotional distress
      response = _emotionDetection.getSupportiveResponse();
    } else {
      response = await _generateGeminiResponse(message);
    }
    
    setState(() => _isTyping = false);
    _addMessage(response, false);

    // If emotional distress detected, trigger alert after supportive response
    if (isEmotionallyDistressed) {
      await _triggerEmotionalSupportAlert();
    }
  }

  Future<void> _triggerEmotionalSupportAlert() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final userData = await _authService.getUserData(user.uid);
      if (userData == null) return;

      // Get current location
      final location = await _locationService.getCurrentLocation();

      // Generate support message
      final supportMessage = _emotionDetection.getSupportAlertMessage(
        '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'
      );

      // Create emotional support alert
      await _authService.createEmotionalSupportAlert(
        senderUid: user.uid,
        senderName: '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}',
        senderPhone: userData['phone'] ?? '',
        senderBloodGroup: userData['bloodGroup'] ?? '',
        senderProfileImage: userData['profileImage'],
        supportMessage: supportMessage,
        location: location,
      );

      print('Emotional support alert sent successfully');
    } catch (e) {
      print('Error triggering emotional support alert: $e');
    }
  }

  bool _isEmergencyMessage(String message) {
    final emergencyKeywords = [
      'chest pain', 'cant breathe', "can't breathe", 'choking',
      'help', 'emergency', 'faint', 'stroke', 'unconscious',
      'bleeding', 'heart attack', 'severe pain', 'burning',
    ];
    final lowerMessage = message.toLowerCase();
    return emergencyKeywords.any((keyword) => lowerMessage.contains(keyword));
  }

  Future<String> _generateGeminiResponse(String userMessage) async {
    debugPrint('🔍 Starting Gemini response generation...');
    debugPrint('📝 User message: $userMessage');
    debugPrint('🔑 API Key status: ${_apiKey.isNotEmpty ? "Present (${_apiKey.length} chars)" : "MISSING"}');
    debugPrint('🤖 Model initialized: ${_model != null ? "YES" : "NO"}');
    
    if (_apiKey == 'YOUR_GEMINI_API_KEY_HERE' || _apiKey.isEmpty) {
      debugPrint('❌ Gemini API key not configured');
      return _getLocalResponse(userMessage);
    }

    if (_model == null) {
      debugPrint('❌ Gemini model not initialized');
      return _getLocalResponse(userMessage);
    }

    try {
      debugPrint('📤 Adding user message to chat history...');
      // Add user message to chat history
      _chatHistory.add(Content.text(userMessage));

      // Build conversation history for context
      final prompt = Content.text(
        '''You are SERA AI (Smart Emergency Response Assistant).

You are:
- Friendly
- Caring
- Intelligent
- Supportive
- Human-like
- Slightly playful

Use emojis naturally.

If the user is stressed, sad, anxious, lonely, depressed, frustrated, or scared:
- Respond supportively
- Give encouragement
- Offer helpful suggestions

If the user asks questions:
- Answer accurately

If the user asks for jokes:
- Tell jokes

If the user asks for riddles:
- Give riddles

If the user asks for study help:
- Help with studies

If the user asks about emergency situations:
- Provide emergency guidance

Keep responses concise and conversational. Be helpful and empathetic.

User's message: $userMessage'''
      );

      debugPrint('📤 Sending request to Gemini...');
      debugPrint('📊 Chat history length: ${_chatHistory.length}');
      debugPrint('🤖 ACTUAL MODEL USED: $_selectedModel');

      // Generate response with chat history
      final response = await _model.generateContent([
        ..._chatHistory,
        prompt,
      ]);

      debugPrint('📥 Received response from Gemini');
      debugPrint('📄 Response text: ${response.text ?? "NULL"}');
      debugPrint('📄 Response candidates: ${response.candidates.length}');

      final aiResponse = response.text ?? "I'm here to help! Could you please rephrase that?";
      
      debugPrint('✅ AI response generated successfully');
      
      // Add AI response to chat history
      _chatHistory.add(Content.model([TextPart(aiResponse)]));

      return aiResponse;
    } catch (e) {
      debugPrint('❌ Error generating Gemini response: $e');
      debugPrint('❌ Error type: ${e.runtimeType}');
      debugPrint('❌ Stack trace: ${StackTrace.current}');
      debugPrint('🔄 Falling back to local AI response');
      
      // Return local response instead of showing error
      return _getLocalResponse(userMessage);
    }
  }

  String _getLocalResponse(String userMessage) {
    final lowerMessage = userMessage.toLowerCase();
    
    // Greetings
    if (lowerMessage.contains('hi') || lowerMessage.contains('hello') || lowerMessage.contains('hey')) {
      final greetings = [
        "Hello! I'm SERA, your AI assistant. How can I help you today? 😊",
        "Hi there! I'm here to help with emergencies, health questions, or just a friendly chat. What's on your mind? 🤖",
        "Hey! I'm SERA. I can assist with emergency guidance, health tips, or general questions. How can I help? ✨",
      ];
      return greetings[(DateTime.now().millisecond) % greetings.length];
    }
    
    // How are you
    if (lowerMessage.contains('how are you') || lowerMessage.contains('how r u')) {
      return "I'm doing great, thanks for asking! I'm here and ready to help you with anything you need. How can I assist you today? 😊";
    }
    
    // Emergency related
    if (lowerMessage.contains('emergency') || lowerMessage.contains('sos') || lowerMessage.contains('help')) {
      return "If you're in an emergency, please call emergency services immediately (108 for ambulance, 100 for police, 101 for fire). For non-emergency situations, I can provide guidance on first aid, safety tips, or help you find nearby hospitals. Stay safe! 🚨";
    }
    
    // Health related
    if (lowerMessage.contains('health') || lowerMessage.contains('doctor') || lowerMessage.contains('hospital') || lowerMessage.contains('medicine')) {
      return "I can help with general health information! For medical emergencies, please call emergency services. For non-emergency health questions, I can provide basic information about symptoms, first aid tips, or help you understand when to see a doctor. What specific health topic would you like to know about? 🏥";
    }
    
    // Mental health support
    if (lowerMessage.contains('sad') || lowerMessage.contains('depressed') || lowerMessage.contains('anxious') || lowerMessage.contains('stressed') || lowerMessage.contains('lonely')) {
      final supportiveMessages = [
        "I'm sorry you're feeling this way. Remember that difficult moments don't last forever, and you have overcome challenges before. Would you like to talk about it, or would you prefer some calming suggestions? 💙",
        "It takes courage to reach out. Whatever you're going through, you don't have to face it alone. I'm here to listen. Would you like some helpful tips for managing stress? 🌸",
        "Thank you for sharing how you're feeling. Your well-being matters. I can suggest some relaxation techniques, motivational quotes, or we can just chat. What would help you most right now? ✨",
      ];
      return supportiveMessages[(DateTime.now().millisecond) % supportiveMessages.length];
    }
    
    // Jokes
    if (lowerMessage.contains('joke') || lowerMessage.contains('funny')) {
      final jokes = [
        "Why don't scientists trust atoms? Because they make up everything! 😄",
        "What do you call a fake noodle? An impasta! 🍝",
        "Why did the scarecrow win an award? Because he was outstanding in his field! 🌾",
        "What do you call a bear with no teeth? A gummy bear! 🐻",
      ];
      return jokes[(DateTime.now().millisecond) % jokes.length];
    }
    
    // Riddles
    if (lowerMessage.contains('riddle')) {
      final riddles = [
        "I speak without a mouth and hear without ears. I have no body, but I come alive with the wind. What am I? Answer: An echo! 🎯",
        "The more you take, the more you leave behind. What am I? Answer: Footsteps! 👣",
        "I have cities, but no houses. I have mountains, but no trees. I have water, but no fish. What am I? Answer: A map! 🗺️",
      ];
      return riddles[(DateTime.now().millisecond) % riddles.length];
    }
    
    // Study help
    if (lowerMessage.contains('study') || lowerMessage.contains('homework') || lowerMessage.contains('exam') || lowerMessage.contains('learn')) {
      return "I'd be happy to help with your studies! I can explain concepts, provide study tips, or help you understand difficult topics. What subject or topic are you working on? 📚";
    }
    
    // App features
    if (lowerMessage.contains('sos') || lowerMessage.contains('location') || lowerMessage.contains('contact')) {
      return "I can help you understand the app features! The SOS button alerts your emergency contacts with your location. You can add emergency contacts in the profile section, and share your live location with trusted people. Would you like step-by-step guidance on any of these features? 📱";
    }
    
    // General questions
    if (lowerMessage.contains('what is') || lowerMessage.contains('explain') || lowerMessage.contains('tell me about')) {
      return "That's a great question! I'd be happy to help explain. Could you provide a bit more detail about what specific topic you'd like me to explain? I can help with various subjects including science, technology, health, and general knowledge. 🧠";
    }
    
    // Thank you
    if (lowerMessage.contains('thank') || lowerMessage.contains('thanks')) {
      return "You're welcome! I'm always here to help. Is there anything else you'd like to know or discuss? 😊";
    }
    
    // Goodbye
    if (lowerMessage.contains('bye') || lowerMessage.contains('goodbye')) {
      return "Goodbye! Take care and stay safe. Remember, I'm here whenever you need help. Have a great day! 👋";
    }
    
    // Default response
    final defaultResponses = [
      "I understand you're asking about: \"$userMessage\". While I'd like to give you a detailed answer, I'm currently operating in offline mode. However, I can help with emergencies, health questions, app guidance, or general topics. Could you rephrase or ask something specific? 🤖",
      "Thanks for your message! I'm here to assist with emergencies, health guidance, app features, or general questions. Could you tell me more about what you'd like to know? I'm happy to help! 😊",
      "I appreciate your question. I can provide help with emergency guidance, health tips, study assistance, or just have a friendly chat. What would be most helpful for you right now? ✨",
    ];
    return defaultResponses[(DateTime.now().millisecond) % defaultResponses.length];
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4FF),
      body: Stack(
        children: [
          Column(
            children: [
              // Header
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF0A2463), Color(0xFF1A3A7A)],
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(16, 50, 16, 13),
                child: Row(
                  children: [
                    const Text(
                      '🤖',
                      style: TextStyle(fontSize: 28),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SERA AI Assistant',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Health · Emergency · General',
                            style: TextStyle(
                              color: Color(0xFFBFD7FF),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF38A169),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    _buildPulsingDot(),
                  ],
                ),
              ),

              // Chat Body
              Expanded(
                child: Container(
                  padding: const EdgeInsets.fromLTRB(13, 13, 13, 6),
                  child: ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.zero,
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == _messages.length && _isTyping) {
                        return _buildTypingIndicator();
                      }
                      final message = _messages[index];
                      return _buildMessageBubble(message);
                    },
                  ),
                ),
              ),

              // Quick Chips
              Container(
                padding: const EdgeInsets.fromLTRB(12, 5, 12, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _quickChips.map((chip) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: InkWell(
                          onTap: () => _handleSendMessage(chip),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              border: Border.all(color: const Color(0xFFBFD7FF)),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            child: Text(
                              chip,
                              style: const TextStyle(
                                color: Color(0xFF0A2463),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              // Input Field
              Container(
                padding: const EdgeInsets.fromLTRB(12, 7, 12, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        decoration: InputDecoration(
                          hintText: 'Ask anything…',
                          hintStyle: const TextStyle(
                            color: Color(0xFFA0AEC0),
                            fontSize: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF7FAFC),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                        onSubmitted: _handleSendMessage,
                      ),
                    ),
                    const SizedBox(width: 9),
                    InkWell(
                      onTap: () => _handleSendMessage(_messageController.text),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFE63946), Color(0xFFC1121F)],
                          ),
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        padding: const EdgeInsets.all(11),
                        child: const Text(
                          '➤',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Floating SOS Button
          Positioned(
            top: 72,
            right: 13,
            child: GestureDetector(
              onTap: () {
                HapticFeedback.heavyImpact();
                // Navigate to SOS or trigger SOS
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('SOS feature - integrate with home screen'),
                    backgroundColor: Color(0xFFE63946),
                  ),
                );
              },
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFE63946),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE63946).withOpacity(0.5),
                      blurRadius: 14,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                child: const Text(
                  '🚨 SOS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPulsingDot() {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 1.0),
      duration: const Duration(milliseconds: 1000),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFF38A169),
              shape: BoxShape.circle,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        children: [
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 280),
              decoration: BoxDecoration(
                gradient: message.isUser
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0A2463), Color(0xFF1A3A7A)],
                      )
                    : null,
                color: message.isEmergency
                    ? const Color(0xFFFFF5F5)
                    : message.isUser
                        ? null
                        : const Color(0xFFEBF2FF),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: message.isUser ? const Radius.circular(16) : const Radius.circular(4),
                  bottomRight: message.isUser ? const Radius.circular(4) : const Radius.circular(16),
                ),
                border: message.isEmergency
                    ? Border.all(color: const Color(0xFFFECACA))
                    : null,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: message.isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: TextStyle(
                      color: message.isUser
                          ? Colors.white
                          : message.isEmergency
                              ? const Color(0xFFC1121F)
                              : const Color(0xFF0A2463),
                      fontSize: 13,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatTimestamp(message.timestamp),
                    style: TextStyle(
                      color: message.isUser
                          ? Colors.white.withOpacity(0.7)
                          : const Color(0xFFA0AEC0),
                      fontSize: 10,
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

  String _formatTimestamp(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    
    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFEBF2FF),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(4),
                bottomRight: Radius.circular(16),
              ),
            ),
            padding: const EdgeInsets.all(13),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                return TweenAnimationBuilder<double>(
                  key: ValueKey(index),
                  tween: Tween(begin: 0.3, end: 1.0),
                  duration: Duration(milliseconds: 400 + (index * 200)),
                  builder: (context, value, child) {
                    return Opacity(
                      opacity: value,
                      child: Container(
                        width: 7,
                        height: 7,
                        margin: const EdgeInsets.only(right: 5),
                        decoration: const BoxDecoration(
                          color: Color(0xFF0A2463),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
