class EmotionDetectionService {
  static final EmotionDetectionService _instance = EmotionDetectionService._internal();
  factory EmotionDetectionService() => _instance;
  EmotionDetectionService._internal();

  // Strong emotional distress indicators
  final List<String> _strongDistressKeywords = [
    'i want to die',
    'i want to kill myself',
    'i feel hopeless',
    'i can\'t handle this anymore',
    'i am tired of everything',
    'nobody understands me',
    'i feel alone',
    'i feel lonely',
    'i am scared',
    'i am frightened',
    'i am depressed',
    'i feel depressed',
    'i feel sad',
    'i want to cry',
    'i am crying',
    'i feel overwhelmed',
    'i am overwhelmed',
    'i feel anxious',
    'i am anxious',
    'i feel stressed',
    'i am stressed',
    'i feel hopeless',
    'i feel worthless',
    'i am worthless',
    'i feel empty',
    'i am empty',
    'i feel like giving up',
    'i want to give up',
    'i feel like ending it',
    'i feel like hurting myself',
    'i want to hurt myself',
    'i feel trapped',
    'i am trapped',
    'i feel helpless',
    'i am helpless',
    'i feel desperate',
    'i am desperate',
    'i feel like i\'m drowning',
    'i feel like i\'m suffocating',
    'i can\'t take it anymore',
    'i can\'t go on',
    'i feel like i\'m falling apart',
    'i feel like i\'m breaking down',
    'i feel like i\'m losing my mind',
    'i feel like i\'m going crazy',
    'i feel like i\'m losing control',
    'i feel like i\'m a burden',
    'i am a burden',
    'everyone would be better off without me',
    'i feel like i don\'t matter',
    'i feel like i don\'t belong',
    'i feel like i don\'t fit in',
    'i feel like i\'m invisible',
    'i feel like i\'m alone in this',
    'i feel like nobody cares',
    'i feel like i\'m all alone',
    'i feel like i have no one',
    'i feel like i\'m isolated',
    'i feel like i\'m rejected',
    'i feel like i\'m abandoned',
    'i feel like i\'m unloved',
    'i feel like i\'m unwanted',
    'i feel like i\'m unimportant',
    'i feel like i\'m insignificant',
    'i feel like i\'m useless',
    'i feel like i\'m a failure',
    'i feel like i\'m a disappointment',
    'i feel like i\'m a loser',
    'i feel like i\'m a mistake',
    'i feel like i\'m worthless',
    'i feel like i\'m hopeless',
    'i feel like i\'m helpless',
    'i feel like i\'m powerless',
    'i feel like i\'m weak',
    'i feel like i\'m broken',
    'i feel like i\'m damaged',
    'i feel like i\'m flawed',
    'i feel like i\'m defective',
    'i feel like i\'m unfixable',
    'i feel like i\'m beyond repair',
    'i feel like i\'m too far gone',
    'i feel like i\'m past the point of no return',
    'i feel like there\'s no hope',
    'i feel like there\'s no way out',
    'i feel like there\'s no escape',
    'i feel like there\'s no solution',
    'i feel like there\'s no answer',
    'i feel like there\'s no help',
    'i feel like there\'s no one to help',
    'i feel like there\'s no one who cares',
    'i feel like there\'s no one who understands',
    'i feel like there\'s no one who listens',
    'i feel like there\'s no one who gets it',
    'i feel like i\'m all alone in my pain',
    'i feel like i\'m all alone in my suffering',
    'i feel like i\'m all alone in my struggle',
    'i feel like i\'m all alone in my darkness',
    'i feel like i\'m all alone in my despair',
    'i feel like i\'m all alone in my hopelessness',
    'i feel like i\'m all alone in my helplessness',
    'i feel like i\'m all alone in my emptiness',
    'i feel like i\'m all alone in my loneliness',
    'i feel like i\'m all alone in my sadness',
    'i feel like i\'m all alone in my grief',
    'i feel like i\'m all alone in my sorrow',
    'i feel like i\'m all alone in my misery',
    'i feel like i\'m all alone in my anguish',
    'i feel like i\'m all alone in my agony',
    'i feel like i\'m all alone in my torment',
    'i feel like i\'m all alone in my pain',
  ];

  // Moderate emotional indicators (not strong enough to trigger alert)
  final List<String> _moderateEmotionKeywords = [
    'i feel sad',
    'i\'m sad',
    'i feel bad',
    'i\'m upset',
    'i feel down',
    'i\'m down',
    'i feel low',
    'i\'m low',
    'i feel unhappy',
    'i\'m unhappy',
    'i feel miserable',
    'i\'m miserable',
    'i feel terrible',
    'i\'m terrible',
    'i feel awful',
    'i\'m awful',
    'i feel horrible',
    'i\'m horrible',
    'i feel not good',
    'i\'m not good',
    'i feel not great',
    'i\'m not great',
    'i feel not okay',
    'i\'m not okay',
    'i feel not well',
    'i\'m not well',
    'i feel not right',
    'i\'m not right',
  ];

  // Supportive response messages for SERA AI
  final List<String> _supportiveResponses = [
    "I'm here with you. Would you like to talk about what's bothering you?",
    "You don't have to handle everything alone. I'm here to listen.",
    "Would you like to listen to some calming music, hear a positive quote, or simply chat for a while?",
    "It's okay to feel this way. Your feelings are valid.",
    "I care about you. Let's work through this together.",
    "You matter, and your feelings matter. I'm here for you.",
    "Take your time. There's no rush. I'm right here.",
    "Whatever you're going through, you don't have to go through it alone.",
    "It's brave of you to share how you're feeling. Thank you for trusting me.",
    "I'm here to support you in any way I can.",
  ];

  // Emotional support alert messages
  final List<String> _supportAlertMessages = [
    "💙 {name} may be feeling sad or emotionally overwhelmed. A kind conversation can make a difference.",
    "💙 Your loved one may need emotional support right now. Please consider checking on them.",
    "💙 A caring message or phone call could help brighten their day.",
    "💙 {name} might be going through a difficult time. Your support could mean a lot.",
    "💙 Sometimes a simple 'how are you?' can make someone's day better.",
    "💙 Your kindness and understanding could be exactly what they need right now.",
  ];

  // Track recent messages to detect patterns
  final List<String> _recentMessages = [];
  final int _maxRecentMessages = 10;

  /// Detect emotional distress in user message
  /// Returns true if strong distress is detected
  bool detectEmotionalDistress(String message) {
    final lowerMessage = message.toLowerCase().trim();
    
    // Add to recent messages
    _recentMessages.add(lowerMessage);
    if (_recentMessages.length > _maxRecentMessages) {
      _recentMessages.removeAt(0);
    }

    // Check for strong distress keywords
    for (final keyword in _strongDistressKeywords) {
      if (lowerMessage.contains(keyword)) {
        return true;
      }
    }

    // Check for repeated negative patterns
    if (_hasRepeatedNegativePattern()) {
      return true;
    }

    return false;
  }

  /// Check if there's a repeated negative pattern in recent messages
  bool _hasRepeatedNegativePattern() {
    if (_recentMessages.length < 3) return false;

    int negativeCount = 0;
    for (final message in _recentMessages) {
      if (_isNegativeMessage(message)) {
        negativeCount++;
      }
    }

    // If 3 or more out of last 10 messages are negative, trigger alert
    return negativeCount >= 3;
  }

  /// Check if a message is negative
  bool _isNegativeMessage(String message) {
    for (final keyword in _strongDistressKeywords) {
      if (message.contains(keyword)) {
        return true;
      }
    }
    return false;
  }

  /// Get a supportive response from SERA AI
  String getSupportiveResponse() {
    final random = DateTime.now().millisecond;
    return _supportiveResponses[random % _supportiveResponses.length];
  }

  /// Get a support alert message
  String getSupportAlertMessage(String userName) {
    final random = DateTime.now().millisecond;
    final template = _supportAlertMessages[random % _supportAlertMessages.length];
    return template.replaceAll('{name}', userName);
  }

  /// Clear recent messages (call when conversation ends)
  void clearRecentMessages() {
    _recentMessages.clear();
  }
}
