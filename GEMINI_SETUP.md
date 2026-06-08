# Gemini API Setup for SERA AI Chat

The SERA AI Chat Assistant requires a Gemini API key to generate dynamic responses. Follow these steps to set it up.

## Step 1: Get a Gemini API Key

1. Go to [Google AI Studio](https://aistudio.google.com/app/apikey)
2. Sign in with your Google account
3. Click "Create API Key"
4. Copy your API key

## Step 2: Configure API Key

1. Open: `lib/screens/chat_screen.dart`
2. Find the line:
   ```dart
   static const String _apiKey = 'YOUR_GEMINI_API_KEY_HERE';
   ```
3. Replace `YOUR_GEMINI_API_KEY_HERE` with your actual API key

## Step 3: Test the App

1. Run `flutter clean`
2. Run `flutter pub get`
3. Run the app on a physical device or emulator
4. Navigate to the SERA AI tab (bottom navigation)
5. Send a message to test the AI response

## Notes

- The Gemini API is free for testing and development
- The chat maintains conversation history during the session
- Emergency keywords are detected locally for immediate response
- All other responses are generated dynamically by Gemini
- The AI personality is defined in the system prompt sent to Gemini

## Troubleshooting

**Chat not responding:**
- Check that your API key is correctly configured
- Ensure you have internet connection
- Check the debug console for error messages

**API quota exceeded:**
- Free tier has usage limits
- Consider upgrading to paid tier for production use

**Slow responses:**
- Gemini API response time depends on server load
- Typing indicator shows while waiting for response
